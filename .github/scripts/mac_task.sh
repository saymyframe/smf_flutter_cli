#!/usr/bin/env bash
# Runs the task $1 of CI in a throwaway virtual machine on our own Mac, in a
# checkout of the commit:
# - macos: what the job macOS of apps.yml does on a Mac of GitHub.
#
# The Mac makes the machine from an image of macOS 26 with the Command Line
# Tools and without Xcode, takes the commit there, and runs this script with
# FLUTTER_VERSION, FLUTTER_SHA256 and DART_SDK as the job has them, and with
# RUNNER_TEMP. own_mac.sh asks the Mac for it.
#
# Ends with 0 when all tests passed and with 1 when some failed, both of which
# are the result of the task. Any other code means that the tests could not
# run, as when a download failed, and the task goes to a Mac of GitHub.
# tools/mac_task_test.dart checks that the tests are those of the job.
set -uo pipefail

not_run() {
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

set_up_flutter() {
  local archive="$RUNNER_TEMP/flutter.zip"
  curl -fsSL --retry 3 -o "$archive" \
    "https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_arm64_${FLUTTER_VERSION}-stable.zip" &&
    echo "$FLUTTER_SHA256  $archive" | shasum -a 256 -c - &&
    unzip -q "$archive" -d "$RUNNER_TEMP" &&
    rm "$archive" &&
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
  local failed=0
  step "Test the packages" \
    dart run melos exec -c 3 --dir-exists=test -- dart test --timeout 3x --reporter expanded --file-reporter json:build/test-results/test.json || failed=1
  step "Test the tools" \
    dart test tools --file-reporter json:build/test-results/tools.json || failed=1
  step "Annotate the failed tests" dart tools/test_annotations.dart
  return "$failed"
}

case "${1:-}" in
  macos) ;;
  *) not_run "there is no task ${1:-without a name}" ;;
esac
step "Set up Flutter" set_up_flutter || not_run "Flutter could not be set up"
export PATH="$RUNNER_TEMP/flutter/bin:$PATH"
step "Check the versions of the tools" check_tools || not_run "a tool is missing or of another version"
step "Get the packages of the workspace" dart pub get || not_run "the packages could not be downloaded"
"$1"
