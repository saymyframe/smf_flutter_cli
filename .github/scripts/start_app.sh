#!/usr/bin/env bash
# Checks that the app in the current directory starts: on the Android
# emulator or device $2 with $1 android, or on the booted iOS simulator
# with the UDID $2 with $1 ios, in at most $3 seconds once the device has
# the app. Neither the build nor the install counts: on a busy runner, the
# build of the Firebase SDK for iOS takes minutes longer than on another,
# and a new iOS simulator takes minutes to install an app that it mostly
# installs in half a minute, which would leave the start no time. The step
# of CI that runs the script limits the build, and the script gives the
# device a time of its own to install the app.
#
# The app has the start check that the CLI keeps in app_tests/start,
# integration_test/start_check.dart, which its matrix tool adds with
# --add-app-tests, and next to it integration_test/start_build_arguments:
# the arguments of the flutter tool that build the app with its values,
# one on each line, such as the argument with which the provider of the
# values of the app gives the build its .env, from the data of the roles of
# the app. The script builds an app with the check as its entry and those
# arguments, so it knows no role and no provider. For Android it builds
# with build_apk.sh, which builds the app again when a package of the
# Android SDK did not download. It installs the app anew, launches it
# with adb or simctl, and waits for the line that the check writes to the
# file smf_start_check in the temporary directory of the app: `passed`, or
# `failed: ` and the problems.
# Nothing connects to the app, unlike flutter test, which must reach the VM
# service of the app and sometimes never does on the emulators and
# simulators of CI (on an iOS simulator, a race of flutter_tools:
# https://github.com/flutter/flutter/issues/181771). So a run that fails
# is not tried again. The script fails when the check fails, when the app
# stops before the check writes its result, as when it crashes at start-up,
# and when the result does not come in time, and then prints the log of
# the app.
#
# $4 is the build mode of the app: debug, as when it is left out, or
# release, on Android only, since Flutter builds no release app for an iOS
# simulator. A release app is what a user installs: R8 shrinks its Java
# and Kotlin code and renames the classes that no rule keeps, so a plugin
# that looks a class up by its name, as through JNI, may work in a debug
# app and fail in a release one. It is built for the ABI of the device
# only, since the machine code of each ABI takes a build of its own. It is
# built with the arguments of integration_test/start_release_arguments too,
# which the matrix tool writes next to the start check, one on each line, from
# the flavor that the app entry role names for a release, since a command
# without --flavor builds the default flavor of the app in release mode too.
# So the release app is what a user ships, and the script names no flavor. A
# debug app gets none of them, so the start of a debug app shows what a
# command without --flavor builds. A
# release app is not debuggable, so run-as cannot read its files: the
# script reads the line that the check prints after `SMF_START_CHECK: ` to
# the log of the device instead, from the process that it launched, so
# that a line of an earlier run, which the log may still have, does not
# count.
#
# Each argument after the mode, <name>=<command>, is an answer: a command
# of CI for a probe of the start check that needs something of CI once the
# app runs, such as a push message, which only a server with a key of the
# project can send. The name has small letters, digits and underscores.
# Once the start check passed, the script waits for the request of the
# probe, smf_start_request_<name> in the temporary directory of the app,
# copies it into a file that only the user of the script may read, and
# runs the command, with bash, in the directory of the app, with the path
# of that file in SMF_START_REQUEST. What gives the verdict on the answer
# depends on the answer:
# - The app, for an answer that sends the app something, such as that push
#   message. The script waits for the verdict of the app,
#   smf_start_report_<name> there: `passed`, or `failed: ` and the problem.
#   When no verdict comes in 150 s, it runs the command again, three times
#   in all, since what the command sent may not have reached the app, as a
#   push message that the server took now and then never reaches the
#   emulator. So such an answer is a command that may run more than once
#   for one request.
# - The exit code of the command, for an answer that asks a server whether
#   what the app sent has come, such as an event of a crash reporter: the
#   server sees what arrived, and the app does not. Exit 0 passes, and any
#   other code fails. The script runs the command once, since the app
#   cannot send again and the command waits for the server itself.
# An app that gives its verdict without a request, as when it has nothing
# to ask for, gets no command, whatever gives the verdict on the answer.
# The app writes each file next to its place and renames it, so that it is
# there only whole. The answers run one after another, in their order, but
# for those that the app does not ask for: integration_test/start_answers,
# which the matrix tool writes next to the start check, lists the answers
# that the probes of the app ask for, one on each line: the name of each,
# with exit-code after it when the exit code of the answer is its verdict.
# The script fails before it builds the app on a line of another form, and
# skips the answers that the file does not list with a notice, so a job of
# CI gives every app of a covering of the providers of a role every answer
# it has, whether the provider of the probe that asks for one is in the app
# or not. Without that file, it runs no answer and fails before it builds
# the app. The script fails when the app writes neither file in 150 s
# after its start check passed, when the command fails or takes more than
# 300 s, when the app gives no verdict in 150 s after each of the three
# commands of an answer whose verdict is the app's, when the app stops
# before it, and when the verdict is not `passed`. It prints no request and
# removes its copy, but the log of the app that it prints shows what the
# app printed itself, such as the address for push messages that a debug
# app prints. Answers need a debug app, whose files the script reads;
# without them, it is done once the start check passed.
# tools/start_app_test.dart tests this protocol.
set -euo pipefail
scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=build_apk.sh
source "$scripts/build_apk.sh"

usage() {
  echo "Usage: $0 <android|ios> <device> <seconds> [debug|release] [<name>=<command>]..." >&2
  exit 64
}
if [ $# -lt 3 ] || [[ ! "$1" =~ ^(android|ios)$ ]] || [[ ! "$3" =~ ^[0-9]+$ ]]; then
  usage
fi
platform="$1"
device="$2"
seconds="$3"
shift 3
mode=debug
if [ $# -gt 0 ] && [[ "$1" =~ ^(debug|release)$ ]]; then
  mode="$1"
  shift
fi
# The answers, by the name of each, their commands, and what gives the
# verdict on each: `app`, or `exit-code` when the exit code of its command
# is the verdict.
answers=()
commands=()
verdicts=()
for argument in "$@"; do
  if [[ ! "$argument" =~ ^[a-z0-9_]+= ]] || [ -z "${argument#*=}" ] ||
    [[ " ${answers[*]-} " == *" ${argument%%=*} "* ]]; then
    usage
  fi
  answers+=("${argument%%=*}")
  commands+=("${argument#*=}")
done
if [ "$platform" = ios ] && [ "$mode" = release ]; then
  echo "Flutter builds no release app for an iOS simulator: start it in debug." >&2
  exit 64
fi
if [ "$mode" = release ] && [ ${#answers[@]} -gt 0 ]; then
  echo "The script cannot read the files of a release app, so it answers no request of one: start it in debug." >&2
  exit 64
fi
check=integration_test/start_check.dart
result=smf_start_check
# When the start check passed, by SECONDS.
passed=
# The copy of the request of the app that an answer is running for, which
# the script removes when it ends, as when the step that runs it times out.
copy=
# The seconds that the commands of `step` have since the last `allow`, what
# they have them for, and when they end by SECONDS.
limit=
purpose=
deadline=

# The arguments of the flutter tool that build the app, those that a release
# build takes too, and the answers that the probes of the app ask for, which
# --add-app-tests writes next to the start check.
build_arguments_file=integration_test/start_build_arguments
release_arguments_file=integration_test/start_release_arguments
answers_file=integration_test/start_answers
needed=("$check" "$build_arguments_file")
if [ "$mode" = release ]; then
  needed+=("$release_arguments_file")
fi
for file in "${needed[@]}"; do
  if [ ! -f "$file" ]; then
    echo "::error::$PWD has no $file: add the start check with the --add-app-tests of packages/smf_flutter_cli/tool/matrix.dart."
    exit 1
  fi
done
# The arguments of the builds of the app: the start check as its entry,
# those of the list, and those of the list of a release build in that mode.
build_arguments=(-t "$check")
add_build_arguments() {
  local argument
  while IFS= read -r argument || [ -n "$argument" ]; do
    if [ -n "$argument" ]; then
      build_arguments+=("$argument")
    fi
  done < "$1"
}
add_build_arguments "$build_arguments_file"
if [ "$mode" = release ]; then
  add_build_arguments "$release_arguments_file"
fi
if [ ${#answers[@]} -gt 0 ]; then
  if [ ! -f "$answers_file" ]; then
    echo "::error::$PWD has no $answers_file, which lists the answers that the probes of the app ask for: add the start check with the --add-app-tests of packages/smf_flutter_cli/tool/matrix.dart."
    exit 1
  fi
  # The names of the answers that the file lists, and of those of them
  # whose exit code is their verdict, each between spaces.
  asked=' '
  by_exit_code=' '
  answer_line='^[a-z0-9_]+( exit-code)?$'
  while IFS= read -r entry || [ -n "$entry" ]; do
    if [ -z "$entry" ]; then
      continue
    elif [[ ! "$entry" =~ $answer_line ]]; then
      echo "::error::The line \"$entry\" of $answers_file names no answer as the script takes it: each line is the name of an answer that the app asks for, with exit-code after it when the exit code of the answer is its verdict. Add the start check with the --add-app-tests of packages/smf_flutter_cli/tool/matrix.dart."
      exit 1
    fi
    asked+="${entry%% *} "
    if [ "$entry" != "${entry%% *}" ]; then
      by_exit_code+="${entry%% *} "
    fi
  done < "$answers_file"
  given=("${answers[@]}")
  given_commands=("${commands[@]}")
  answers=()
  commands=()
  for ((index = 0; index < ${#given[@]}; index++)); do
    if [[ "$asked" == *" ${given[$index]} "* ]]; then
      answers+=("${given[$index]}")
      commands+=("${given_commands[$index]}")
      if [[ "$by_exit_code" == *" ${given[$index]} "* ]]; then
        verdicts+=(exit-code)
      else
        verdicts+=(app)
      fi
    else
      echo "::notice::The app asks for no answer ${given[$index]}: no probe of it lists it in $answers_file, so the script skips it."
    fi
  done
fi

# Runs the command after $1 for at most $1 seconds, with perl rather than
# timeout, which the macOS runners lack; a command that runs out of time
# ends with 142, killed by SIGALRM.
within() {
  local limit="$1"
  shift
  perl -e 'alarm shift; exec @ARGV' "$limit" "$@"
}

# Builds the app with the command after $1, which names it, and fails when
# it fails.
build() {
  local name="$1" code=0
  shift
  "$@" || code=$?
  if [ "$code" -ne 0 ]; then
    echo "::error::$name failed with the exit code $code."
    exit 1
  fi
}

# Gives the commands of `step` from here on $1 seconds in all, and $2 says
# what for in the error of the one that runs out of them.
allow() {
  limit="$1"
  purpose="$2"
  deadline=$((SECONDS + limit))
}

# Runs the command after $1, which names it, in the seconds that are left,
# and fails when it fails. Prints how long the command took, so that the
# log of a run that ran out of time shows what the device was slow with.
step() {
  local name="$1" left=$((deadline - SECONDS)) began=$SECONDS code=0
  shift
  if [ "$left" -gt 0 ]; then
    within "$left" "$@" || code=$?
  else
    code=142
  fi
  if [ "$code" -eq 142 ]; then
    echo "::error::$name did not finish in the $limit s $purpose."
    exit 1
  elif [ "$code" -ne 0 ]; then
    echo "::error::$name failed with the exit code $code."
    exit 1
  fi
  echo "$name took $((SECONDS - began)) s."
}

# Runs the command after $1, which names it, for at most 60 s, whether it
# fails or not, as when the device has no app to stop or to remove, and
# prints how long it took.
attempt() {
  local name="$1" began=$SECONDS
  shift
  within 60 "$@" 2> /dev/null || true
  echo "$name took $((SECONDS - began)) s."
}

# Sets line to what the command in the arguments prints, without the
# carriage returns of adb shell, and fails when it fails or prints nothing.
got() {
  line="$("$@" 2> /dev/null | tr -d '\r')" && [ -n "$line" ]
}

# Runs the command in the arguments until it succeeds, as long as `alive`
# finds the app running and the time of `allow` lasts. Returns 1 when the
# app stopped and 2 when the time ran out, once it printed the log of the
# app with `show_log`.
poll() {
  while :; do
    if "$@"; then
      return 0
    fi
    if ! alive; then
      # What the command waits for may have come just before the app
      # stopped.
      if "$@"; then
        return 0
      fi
      show_log
      return 1
    fi
    if [ "$SECONDS" -ge "$deadline" ]; then
      show_log
      return 2
    fi
    sleep 1
  done
}

# Waits for the result of the check, which the command in the arguments
# prints once the app wrote it, as long as `alive` finds the app running.
# Fails when the result is not `passed`, when the app stops before it, and
# when it does not come in the time that is left, and then prints the log
# of the app with `show_log`.
wait_for_result() {
  local launched=$SECONDS code=0
  poll got "$@" || code=$?
  if [ "$code" -eq 1 ]; then
    echo "::error::The app stopped $((SECONDS - launched)) s after it was launched, before its start check wrote a result."
    exit 1
  elif [ "$code" -ne 0 ]; then
    echo "::error::The start check of the app wrote no result in the $seconds s of the start of the app, $((SECONDS - launched)) s of them after the app was launched."
    exit 1
  fi
  if [ "$line" != passed ]; then
    show_log
    echo "::error::The start check of the app $line"
    exit 1
  fi
  echo "The start check of the app passed $((SECONDS - launched)) s after the app was launched, $SECONDS s after the script started."
  passed=$SECONDS
}

# Runs the answers, one after another, once the start check passed.
answer_all() {
  local index
  for ((index = 0; index < ${#answers[@]}; index++)); do
    answer "${answers[$index]}" "${commands[$index]}" "${verdicts[$index]}"
  done
}

# Sets line to the verdict of the app on the answer $1 and reported to 1,
# or else to its request and reported to nothing; fails when the app wrote
# neither.
asked_or_reported() {
  if got "${platform}_file" "smf_start_report_$1"; then
    reported=1
  elif got "${platform}_file" "smf_start_request_$1"; then
    reported=
  else
    return 1
  fi
}

# Runs the command $2 of the answer $1 once, for at most 300 s, with the
# request $3 of the app in a copy that only the user of the script may
# read, which it removes. Fails when the command fails, once it printed the
# log of the app, with $4 after the exit code in the error.
run_answer() {
  local name="$1" command="$2" request="$3" why="$4" began=$SECONDS code=0
  # mktemp makes a file that only the user of the script may read.
  copy="$(mktemp "${TMPDIR:-/tmp}/smf_start_request_$name.XXXXXX")"
  printf '%s\n' "$request" > "$copy"
  within 300 env SMF_START_REQUEST="$copy" bash -c "$command" < /dev/null || code=$?
  rm -f "$copy"
  copy=
  if [ "$code" -ne 0 ]; then
    show_log
    if [ "$code" -eq 142 ]; then
      echo "::error::The answer $name did not finish in 300 s."
    else
      echo "::error::The answer $name failed with the exit code $code$why."
    fi
    exit 1
  fi
  echo "The answer $name took $((SECONDS - began)) s."
}

# Runs the answer $1, the command $2, for the request of the app, and fails
# unless the verdict on it is `passed`: the verdict of the app with $3 app,
# and the exit code of the command with $3 exit-code (see the top).
answer() {
  local name="$1" command="$2" verdict="$3" began code=0
  allow 150 "that the app has to ask for the answer $name"
  poll asked_or_reported "$name" || code=$?
  if [ "$code" -eq 1 ]; then
    echo "::error::The app stopped $((SECONDS - passed)) s after its start check passed, before it asked for the answer $name."
    exit 1
  elif [ "$code" -ne 0 ]; then
    echo "::error::The app did not ask for the answer $name in the $limit s after its start check passed: a probe of its start check writes the request smf_start_request_$name into the temporary directory of the app."
    exit 1
  fi
  if [ -z "$reported" ]; then
    echo "The app asked for the answer $name $((SECONDS - passed)) s after its start check passed."
    local request="$line" attempt
    if [ "$verdict" = exit-code ]; then
      run_answer "$name" "$command" "$request" \
        ': the server did not get what the app sent, as its output above tells'
      echo "The answer $name passed $((SECONDS - passed)) s after the start check of the app passed: the server got what the app sent."
      return
    fi
    for attempt in 1 2 3; do
      began=$SECONDS
      run_answer "$name" "$command" "$request" ''
      code=0
      allow 150 "that the app has to give its verdict on the answer $name"
      poll got "${platform}_file" "smf_start_report_$name" || code=$?
      if [ "$code" -eq 0 ]; then
        break
      elif [ "$code" -eq 1 ]; then
        echo "::error::The app stopped $((SECONDS - began)) s after the answer $name began, before it gave its verdict on it."
        exit 1
      elif [ "$attempt" -lt 3 ]; then
        echo "::warning::The app gave no verdict on the answer $name in the $limit s after the answer, attempt $attempt of 3; running the answer again, since what it sent may not have reached the app."
      fi
    done
    if [ "$code" -ne 0 ]; then
      echo "::error::The app wrote no verdict on the answer $name in the $limit s after each of the 3 answers: its check of the answer writes smf_start_report_$name into the temporary directory of the app."
      exit 1
    fi
  fi
  if [ "$line" != passed ]; then
    show_log
    echo "::error::The check of the answer $name in the app $line"
    exit 1
  fi
  echo "The check of the answer $name in the app passed $((SECONDS - passed)) s after its start check passed."
}

android() {
  local sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
  if [ -z "$sdk" ]; then
    if [ "$(uname)" = Darwin ]; then
      sdk="$HOME/Library/Android/sdk"
    else
      sdk="$HOME/Android/Sdk"
    fi
  fi
  adb=("$sdk/platform-tools/adb" -s "$device")
  if [ "$mode" = release ]; then
    android_target
    build 'flutter build apk' build_apk --release --target-platform "$target" "${build_arguments[@]}"
  else
    build 'flutter build apk' build_apk --debug "${build_arguments[@]}"
  fi
  # The application id and the activity that starts the app, from the APK,
  # with aapt2 of the newest build tools of the Android SDK.
  local apk build_tools badging activity
  android_apk
  build_tools="$(ls "$sdk/build-tools" | sort -t . -k1,1n -k2,2n -k3,3n | tail -n 1)"
  badging="$("$sdk/build-tools/$build_tools/aapt2" dump badging "$apk")"
  id="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<< "$badging")"
  activity="$(sed -n "s/^launchable-activity: name='\([^']*\)'.*/\1/p" <<< "$badging")"
  if [ -z "$id" ] || [ -z "$activity" ]; then
    echo "$badging"
    echo "::error::aapt2 finds no application id or activity to start in $apk."
    exit 1
  fi
  echo "Starting $id/$activity on $device."
  # An emulator of CI installs the app in less than 10 s.
  allow 120 'that the device has to install the app'
  step 'adb install' "${adb[@]}" install -r "$apk"
  trap '[ -z "$copy" ] || rm -f "$copy"; within 30 "${adb[@]}" shell am force-stop "$id" || true' EXIT
  # pm clear stops the app and deletes its data, with the result of an
  # earlier run.
  step 'adb shell pm clear' "${adb[@]}" shell pm clear "$id"
  android_network
  within 30 "${adb[@]}" logcat -c || true
  allow "$seconds" 'of the start of the app'
  step 'adb shell am start' "${adb[@]}" shell am start -W -n "$id/$activity"
  if [ "$mode" = release ]; then
    # The process that the script launched, whose lines of the log count.
    pid="$(within 30 "${adb[@]}" shell pidof "$id" 2> /dev/null | tr -d '\r')" || pid=
    pid="${pid%% *}"
    wait_for_result android_logged_result
  else
    wait_for_result android_file "$result"
  fi
  answer_all
  android_printed
}

# Waits until the device has a route to the internet, and turns its Wi-Fi
# off and on when it has none after 30 s, which makes Android set the network
# up anew. Without a route 60 s after that, it fails for an app that gets
# answers, since those come over the network, as a push message does: the
# probes would fail one after another and blame the services of the app. An
# app without answers starts all the same, as its probes find nothing wrong
# with a service that they do not reach.
android_network() {
  if android_online_in 30; then
    return
  fi
  echo "::warning::$device has no route to the internet after 30 s; turning its Wi-Fi off and on."
  within 30 "${adb[@]}" shell svc wifi disable || true
  sleep 2
  within 30 "${adb[@]}" shell svc wifi enable || true
  if android_online_in 60; then
    echo "$device has a route to the internet again."
    return
  fi
  local state="$device has no route to the internet, also 60 s after its Wi-Fi was turned off and on"
  # What the next one to read the log needs to find out why.
  within 30 "${adb[@]}" shell ip address || true
  if [ ${#answers[@]} -gt 0 ]; then
    echo "::error::$state. The answers of the app (${answers[*]}) need the network, so the script does not start the app. This tells nothing of the app or of its services."
    exit 1
  fi
  echo "::warning::$state; starting the app without the network."
}

# Whether the device gets a route to the internet in $1 seconds.
android_online_in() {
  local until=$((SECONDS + $1))
  while android_offline; do
    if [ "$SECONDS" -ge "$until" ]; then
      return 1
    fi
    sleep 1
  done
}

# Whether the kernel of the device has no route to the internet. The
# question is not whether Android has a network: an emulator of CI had one
# without a route, so that each lookup of a host failed (ENETUNREACH), and
# `dumpsys connectivity` named it as the default network. Only the answer of
# the kernel counts, so that a device that cannot be asked starts the app.
android_offline() {
  local route
  route="$(within 30 "${adb[@]}" shell ip route get 8.8.8.8 2>&1)" || true
  [[ "$route" == *'Network is unreachable'* ]]
}

# Sets apk to the APK that the build left for the build mode: app-debug.apk,
# or with a flavor app-dev-debug.apk, whose name Flutter makes of the flavor
# of the build. So the script knows no name of a flavor. An APK of the other
# mode may be next to it, as the debug app that CI starts before the release
# one of the same app. Fails unless the mode has one APK, since a second one
# may be what an earlier build left, and prints the APKs of the directory.
android_apk() {
  local directory=build/app/outputs/flutter-apk all found
  shopt -s nullglob
  all=("$directory"/*.apk)
  found=("$directory"/app*-"$mode".apk)
  shopt -u nullglob
  if [ ${#found[@]} -ne 1 ]; then
    echo "::error::flutter build apk left ${#found[@]} APKs of the mode $mode, where the script installs one. All the APKs in $directory: ${all[*]:-none}."
    exit 1
  fi
  apk="${found[0]}"
}

# Prints the file $1 of the temporary directory of the app. The files of a
# debug app can be read with run-as, which starts in the directory of its
# data. The temporary directory of Dart is code_cache/ there: Flutter gives
# the engine the code cache of the app as its cache directory
# (--cache-dir-path), which the Dart VM takes as systemTemp.
android_file() {
  within 30 "${adb[@]}" shell run-as "$id" cat "code_cache/$1"
}

# Sets target to the target platform of Flutter for the ABI of the device,
# such as android-arm64 for arm64-v8a, the one ABI that a release app is
# built for.
android_target() {
  local abi
  abi="$(within 30 "${adb[@]}" shell getprop ro.product.cpu.abi 2> /dev/null | tr -d '\r')" || abi=
  case "$abi" in
    arm64-v8a) target=android-arm64 ;;
    x86_64) target=android-x64 ;;
    armeabi-v7a) target=android-arm ;;
    *)
      echo "::error::Flutter builds no release app for the ABI '$abi' of the device $device."
      exit 1
      ;;
  esac
}

# The result that the check printed to the log of the device after
# `SMF_START_CHECK: `, with the tag flutter, from the process $pid. A line
# longer than the log takes is cut short there, which leaves a failure a
# failure.
android_logged_result() {
  [ -n "$pid" ] || return 1
  within 30 "${adb[@]}" logcat -d --pid="$pid" -s flutter |
    sed -n 's/^.*SMF_START_CHECK: //p' | tail -n 1
}

# What the app printed: the lines of Flutter in the log of the device.
android_printed() {
  within 60 "${adb[@]}" logcat -d -s flutter || true
}

android_alive() {
  [ -n "$(within 30 "${adb[@]}" shell pidof "$id" 2> /dev/null | tr -d '\r')" ]
}

# What the app printed, and the end of the log of the device, with the
# crash of the app if it crashed.
android_log() {
  echo "What the app printed:"
  android_printed
  echo "The end of the log of the device:"
  within 60 "${adb[@]}" logcat -d | tail -n 150 || true
}

ios() {
  # The matrix tool adds the start check with flutter pub add, which may
  # leave a fetch of Swift packages running that breaks the build.
  "$scripts/stop_swift_package_fetch.sh"
  # For the architecture of the Mac only, which the simulator runs, as
  # flutter run and flutter test build an app for a simulator: Flutter
  # passes FLUTTER_XCODE_ARCHS to Xcode as ARCHS. (With Xcode 27, Flutter
  # before 3.44.8 fails to build for both: the lipo of Xcode 27 takes only
  # one architecture after -verify_arch.)
  build 'flutter build ios' env FLUTTER_XCODE_ARCHS="$(uname -m)" \
    flutter build ios --simulator --debug "${build_arguments[@]}"
  local app=build/ios/iphonesimulator/Runner.app launched
  id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")"
  executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Info.plist")"
  echo "Starting $id on $device."
  # A new simulator on a macOS runner of CI mostly has the app in 20 to
  # 70 s, but one took over 200 s, and another was not done after 240 s.
  allow 480 'that the device has to install the app'
  # A new install, without the data of an earlier run and its result.
  attempt 'xcrun simctl terminate' xcrun simctl terminate "$device" "$id"
  attempt 'xcrun simctl uninstall' xcrun simctl uninstall "$device" "$id"
  step 'xcrun simctl install' xcrun simctl install "$device" "$app"
  trap '[ -z "$copy" ] || rm -f "$copy"; within 60 xcrun simctl terminate "$device" "$id" 2> /dev/null || true' EXIT
  # The container of the data of the app, whose tmp/ is the temporary
  # directory of the app.
  data="$(within 60 xcrun simctl get_app_container "$device" "$id" data)"
  since="$(date '+%Y-%m-%d %H:%M:%S')"
  allow "$seconds" 'of the start of the app'
  launched="$(within 60 xcrun simctl launch "$device" "$id")" || {
    echo "::error::xcrun simctl launch failed: $launched"
    exit 1
  }
  # The app runs as a process of the Mac: simctl prints `<id>: <pid>`.
  pid="${launched##*: }"
  wait_for_result ios_file "$result"
  answer_all
  ios_printed
}

# Prints the file $1 of the temporary directory of the app, tmp/ of the
# container of its data.
ios_file() {
  within 30 cat "$data/tmp/$1"
}

# What the app printed: the lines of Flutter in the log of the simulator.
ios_printed() {
  within 60 xcrun simctl spawn "$device" log show --style compact --start "$since" \
    --predicate "process == \"$executable\" AND eventMessage BEGINSWITH \"flutter: \"" || true
}

ios_alive() {
  kill -0 "$pid" 2> /dev/null
}

# What the app printed, the end of its log, and its crash report if it
# crashed.
ios_log() {
  echo "What the app printed:"
  ios_printed
  echo "The end of the log of the app:"
  within 60 xcrun simctl spawn "$device" log show --style compact --start "$since" \
    --predicate "process == \"$executable\"" | tail -n 100 || true
  local report
  report="$(find "$HOME/Library/Logs/DiagnosticReports" -name "$executable-*.ips" -newermt "$since" 2> /dev/null | head -n 1)"
  if [ -n "$report" ]; then
    echo "The crash report $report:"
    head -n 120 "$report"
  fi
}

alive() { "${platform}_alive"; }
show_log() { "${platform}_log"; }

"$platform"
