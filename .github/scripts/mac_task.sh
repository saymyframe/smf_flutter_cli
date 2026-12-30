#!/usr/bin/env bash
# Runs the task $1 of CI in a throwaway virtual machine on our own Mac, in a
# checkout of the commit:
# - macos: what the job macOS of mac.yml does on a Mac of GitHub.
# - ios: what a job of the matrix ios of mac.yml does there, for one item of
#   the plan: it builds the app $APP and starts the app $START, either of
#   which may be empty. With DEFAULT_OUTPUT=true, it also starts $START as
#   smf create makes it by default.
# - ios-firebase: what a job of the matrix ios-firebase of mac.yml does there:
#   it archives the app $APP, and configures it once more with Firebase and
#   starts it. With REGISTER_FIREBASE_APPS=1, and not with 0, flutterfire may
#   register the app in the Firebase project of CI.
# For the last two, it takes the commands of the steps, with their times and
# directories, from mac.yml itself, so that they cannot drift apart.
#
# The Mac makes the machine from an image of macOS 26, for macos with the
# Command Line Tools and without Xcode, and for the other two with the Xcode of
# each job. It takes the commit there, and runs this script with
# FLUTTER_VERSION, FLUTTER_SHA256 and DART_SDK as the job has them, and with
# RUNNER_TEMP. The script reads the keys of the task from its input, each with
# a zero byte at its end: CI_APP_ENV and REVENUECAT_SECRET_KEY in this order for
# ios, and FIREBASE_SERVICE_ACCOUNT for ios-firebase. An image may have the
# archive of Flutter in ~/flutter, by the name that it has on the server.
#
# Ends with 0 when all tests passed and with 1 when some failed, both of which
# are the result of the task: a build, an archive or a start is a test too. Any
# other code means that the tests could not run, as when a download failed or
# a key is missing, and the task goes to a Mac of GitHub.
# tools/mac_task_test.dart checks that the script does what the jobs do.
set -uo pipefail

# The keys come first, into variables that are not exported. In the machine,
# every process can read the environment that another one started with, and
# this script runs until the end of the task. The steps run packages of others,
# which need no key, so only the step that needs one gets it there.
# Without its zero byte, a key may lack its end, and so it does not count.
ci_app_env="" revenuecat_secret_key="" firebase_service_account=""
case "${1:-}" in
  ios)
    IFS= read -r -d '' ci_app_env || ci_app_env=""
    IFS= read -r -d '' revenuecat_secret_key || revenuecat_secret_key=""
    ;;
  ios-firebase)
    IFS= read -r -d '' firebase_service_account || firebase_service_account=""
    ;;
esac

# The apps leave the environment, so that a step gets what its env in mac.yml
# has and nothing more. With GITHUB_ACTIONS, the matrix tool would print each
# value of CI_APP_ENV as a mask for the runner. No runner reads the output of
# the machine as commands, so the log would show the value.
to_build="${APP:-}" to_start="${START:-}" default_output="${DEFAULT_OUTPUT:-}"
register_firebase_apps="${REGISTER_FIREBASE_APPS:-}"
unset APP START DEFAULT_OUTPUT REGISTER_FIREBASE_APPS GITHUB_ACTIONS

task="${1:-}"
# 1 once a test failed.
failed=0

# Ends the script when something other than a test failed. A test that failed
# before is the result all the same.
not_run() {
  if [ "$failed" -ne 0 ]; then
    echo "The rest of the tests could not run: $1."
    exit 1
  fi
  echo "The tests could not run: $1."
  exit 3
}

# Prints a line with the name of a step, and with its time once it ended.
step() {
  local name=$1 start=$SECONDS code=0
  shift
  echo "== $name"
  "$@" < /dev/null || code=$?
  echo "== $name: $((SECONDS - start)) s, exit code $code"
  return "$code"
}

# Runs a command in the directory $1 for at most $2 minutes, with perl rather
# than timeout, which macOS lacks. It then ends with 142, by SIGALRM. What the
# command started may still run, until the machine is deleted. A command that
# is not there ends with 127, as in bash: perl itself would go on, and end
# with 0.
within() {
  local directory=$1 minutes=$2
  shift 2
  (cd "$directory" && exec perl -e 'alarm shift; exec @ARGV; exit 127' "$((minutes * 60))" "$@")
}

# Runs the step $1 of the job of mac.yml as GitHub does: its commands with
# bash -e, in its directory and in its time, and what it writes to $GITHUB_ENV
# for the steps after it. A step without a time of its own has 15 minutes,
# where the longest one, the generation of an app, takes 2: on GitHub the time
# of the job ends a download that hangs, and here the machine would end without
# a result.
# A step that runs out of its time tells more of this Mac than of the commit.
run_step() {
  local commands="$RUNNER_TEMP/step.sh" directory minutes line code=0
  jq -er --arg name "$1" \
    '[.steps[] | select(.name == $name) | .run] | if length == 1 then .[0] else empty end' \
    <<< "$job" > "$commands" || not_run "the job $task has no one step \"$1\" with commands"
  minutes="$(jq -r --arg name "$1" '.steps[] | select(.name == $name) | ."timeout-minutes" // 15' <<< "$job")"
  directory="$(jq -r --arg name "$1" '.steps[] | select(.name == $name) | ."working-directory" // "."' <<< "$job")"
  : > "$GITHUB_ENV"
  step "$1" within "$directory" "$minutes" bash -e "$commands" || code=$?
  [ "$code" -ne 142 ] || not_run "the step \"$1\" ran out of its $minutes minutes"
  while IFS= read -r line; do
    export "${line?}" || not_run "the step \"$1\" wrote more than lines NAME=value to GITHUB_ENV"
  done < "$GITHUB_ENV"
  return "$code"
}

# The archive of the image saves the download of 2 GB, and counts only with
# the SHA-256 that the job asks for.
set_up_flutter() {
  local archive="$HOME/flutter/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip"
  if [ ! -f "$archive" ] || ! echo "$FLUTTER_SHA256  $archive" | shasum -a 256 -c -; then
    archive="$RUNNER_TEMP/flutter.zip"
    curl -fsSL --retry 3 -o "$archive" \
      "https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip" &&
      echo "$FLUTTER_SHA256  $archive" | shasum -a 256 -c - || return
  fi
  unzip -q "$archive" -d "$RUNNER_TEMP" &&
    rm -f "$RUNNER_TEMP/flutter.zip" &&
    "$RUNNER_TEMP/flutter/bin/flutter" --disable-analytics
}

check_tools() {
  flutter --version --machine > "$RUNNER_TEMP/flutter.json" &&
    jq -e --arg flutter "$FLUTTER_VERSION" --arg dart "$DART_SDK" \
      '.frameworkVersion == $flutter and (.dartSdkVersion | startswith($dart))' \
      "$RUNNER_TEMP/flutter.json" || return
  sw_vers
  which -a ruby
  ruby --version
  # The tests that change an Xcode project need it. The image of GitHub has it.
  # Without it they skip themselves, so ruby has to find it after the install.
  local version="require 'xcodeproj'; puts \"xcodeproj #{Xcodeproj::VERSION}\""
  ruby -e "$version" 2> /dev/null ||
    { gem install xcodeproj --no-document && ruby -e "$version"; }
}

macos() {
  step "Test the packages" \
    dart run melos exec -c 3 --dir-exists=test -- dart test --timeout 3x --reporter expanded --file-reporter json:build/test-results/test.json || failed=1
  step "Test the tools" \
    dart test tools --file-reporter json:build/test-results/tools.json || failed=1
  step "Annotate the failed tests" dart tools/test_annotations.dart
  return "$failed"
}

ios() {
  and_annotate build_and_start
}

ios-firebase() {
  and_annotate archive_and_configure
}

# Runs $1, the steps of a task, and then annotates the tests that failed, also
# when one of the steps ended the task.
and_annotate() {
  local code=0
  ("$1") || code=$?
  step "Annotate the failed tests" dart tools/test_annotations.dart
  return "$code"
}

# Takes the job of the task from mac.yml, for run_step, and its Xcode.
take_job() {
  export GITHUB_WORKSPACE=$PWD GITHUB_ENV="$RUNNER_TEMP/github_env"
  job="$(dart tools/workflow_job.dart "$task")" || not_run "mac.yml has no job $task"
  DEVELOPER_DIR="$(jq -r '.env.DEVELOPER_DIR // ""' <<< "$job")"
  [ -d "$DEVELOPER_DIR" ] || not_run "the image has no ${DEVELOPER_DIR:-Xcode of the job}"
  export DEVELOPER_DIR
  step "Check the version of Xcode" xcodebuild -version || not_run "Xcode does not work"
  run_step "Check that Xcode is a final version" || not_run "the Xcode of the image is no final version"
}

# The steps of the job ios that check something, in their order. As there, the
# second app starts also when the build of the first one failed.
build_and_start() {
  take_job
  # The step that generates the app to start checks this too, but only after
  # the build of the other one.
  CI_APP_ENV="$ci_app_env" step "Check the values of CI_APP_ENV" dart tools/ci_app_env.dart ||
    not_run "the key CI_APP_ENV lacks a value"

  if [ -n "$to_build" ]; then
    APP="$to_build" run_step "Generate the app with every module" ||
      not_run "the app to build could not be generated"
    # The first of the two names the entry of a cache that only the Macs of
    # GitHub take. But when it fails, so does the job, before the build.
    run_step "Find what the app builds with for iOS" &&
      run_step "Build the app with every module for the iOS simulator" || failed=1
  fi
  if [ -n "$to_start" ]; then
    APP="$to_start" CI_APP_ENV="$ci_app_env" \
      run_step "Generate the app without external services to start" ||
      not_run "the app to start could not be generated"
    run_step "Boot an iOS simulator" || not_run "no simulator started"
    REVENUECAT_SECRET_KEY="$revenuecat_secret_key" \
      SMF_REVENUECAT_SECRET_KEY="$RUNNER_TEMP/revenuecat-secret-key" \
      run_step "Start the app without external services on the iOS simulator, and grant it premium access in RevenueCat" || failed=1
    if [ "$default_output" = true ]; then
      APP="$to_start" run_step "Generate the app without external services as smf create makes it by default" ||
        not_run "the app as smf create makes it by default could not be generated"
      run_step "Start the app without external services as smf create makes it by default on the iOS simulator" || failed=1
    fi
  fi
  return "$failed"
}

# The steps of the job ios-firebase that check something, in their order. As
# there, the second app comes also when a check of the first one failed.
archive_and_configure() {
  local project=saymyframe-app-cli
  take_job

  APP="$to_build" run_step "Generate the app with every module to archive" ||
    not_run "the app to archive could not be generated"
  # The first step is there for the same reason as in the task ios.
  if run_step "Find what the app builds with for iOS" &&
    run_step "Archive the app with every module"; then
    run_step "Release the archive of the app with every module to a stand-in for TestFlight" || failed=1
  else
    failed=1
  fi

  APP="$to_build" run_step "Generate the app with every module to configure with Firebase" ||
    not_run "the app to configure could not be generated"
  # Only now, since the app to archive has to bring its own FlutterFire CLI.
  run_step "Install the Firebase CLI and the FlutterFire CLI" ||
    not_run "the Firebase CLI or the FlutterFire CLI could not be installed"
  step "Check that Firebase takes the key of the service account" check_firebase_key "$project" ||
    not_run "Firebase refused the key FIREBASE_SERVICE_ACCOUNT, or gave no answer"
  local configured=1
  FIREBASE_SERVICE_ACCOUNT="$firebase_service_account" \
    SMF_FIREBASE_PROJECT="$project" \
    SMF_FIREBASE_SERVICE_ACCOUNT="$RUNNER_TEMP/firebase-service-account.json" \
    SMF_FIREBASE_PLATFORM=ios \
    SMF_FIREBASE_REGISTER="$register_firebase_apps" \
    run_step "Configure the app with every module with Firebase for iOS" || { configured=0; failed=1; }
  run_step "Delete the key of the service account" || not_run "the file of the key could not be deleted"
  # The steps below need the app with Firebase.
  [ "$configured" = 1 ] || return 1

  SMF_FIREBASE_PROJECT="$project" \
    run_step "Check the sign-in methods and the URL schemes of the app with every module in Firebase" || failed=1
  run_step "Check the build phase for Crashlytics of the app with every module" || failed=1
  run_step "Boot an iOS simulator" || not_run "no simulator started"
  run_step "Start the app with every module on the iOS simulator" || failed=1
  return "$failed"
}

# Asks Firebase for the iOS apps of the project $1 with the key of the service
# account, as the test that configures the app does first. There, a key that
# Firebase refuses would count as a failed test. The key is in a file for as
# long as the Firebase CLI reads it, in the place where the job has it too.
check_firebase_key() {
  local file="$RUNNER_TEMP/firebase-service-account.json" output code=0
  (umask 077 && printf '%s' "$firebase_service_account" > "$file") || return
  if jq -e .private_key "$file" > /dev/null 2>&1; then
    output="$(GOOGLE_APPLICATION_CREDENTIALS="$file" \
      within . 2 firebase apps:list IOS --project="$1" 2>&1)" || code=$?
    # Why it failed. The list of the apps is nothing for the log.
    [ "$code" -eq 0 ] || echo "$output"
  else
    # The error of the Firebase CLI would show a part of the text.
    echo "The key is no JSON with the private key of a service account."
    code=1
  fi
  rm -f "$file"
  return "$code"
}

# bash itself ends a script that misses a variable with 1, as a failed test.
for name in HOME RUNNER_TEMP FLUTTER_VERSION FLUTTER_SHA256 DART_SDK; do
  [ -n "${!name:-}" ] || not_run "the script got no $name"
done
case "$task" in
  macos) ;;
  ios)
    # The task must not pass with less than the job checks: without a key, a
    # step only prints a notice.
    [ -n "$to_build$to_start" ] || not_run "the task ios got no app"
    [ -n "$ci_app_env" ] || not_run "the task ios got no key CI_APP_ENV"
    [ -n "$revenuecat_secret_key" ] || not_run "the task ios got no key REVENUECAT_SECRET_KEY"
    [[ "$default_output" =~ ^(true|false)?$ ]] || not_run "DEFAULT_OUTPUT is neither true nor false"
    ;;
  ios-firebase)
    [ -n "$to_build" ] || not_run "the task ios-firebase got no app"
    [ -n "$firebase_service_account" ] || not_run "the task ios-firebase got no key FIREBASE_SERVICE_ACCOUNT"
    [[ "$register_firebase_apps" =~ ^[01]$ ]] || not_run "REGISTER_FIREBASE_APPS is neither 0 nor 1"
    ;;
  *) not_run "there is no task ${task:-without a name}" ;;
esac
step "Set up Flutter" set_up_flutter || not_run "Flutter could not be set up"
export PATH="$RUNNER_TEMP/flutter/bin:$PATH"
step "Check the versions of the tools" check_tools || not_run "a tool is missing or of another version"
step "Get the packages of the workspace" dart pub get || not_run "the packages could not be downloaded"
"$task"
