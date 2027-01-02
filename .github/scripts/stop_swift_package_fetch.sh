#!/usr/bin/env bash
# Stops the fetch of Swift packages that an earlier flutter command left
# running for the app in the current directory, before CI builds the app for
# iOS.
#
# In Flutter 3.44.0 and 3.44.1, `flutter pub get` and `flutter pub add`
# start `xcodebuild -resolvePackageDependencies` for the app and do not wait
# for it. With a cold cache it runs for minutes, so it may still run when CI
# builds the app. The build then deletes ios/Flutter/ephemeral/Packages/.packages
# and links each plugin there again, while the fetch writes .swiftpm into the
# same plugins. When it does so between the two, it makes a directory where
# the link belongs, and the build fails before it compiles anything:
# "PathExistsException: Cannot create link, path =
# '.../.packages/google_mobile_ads-9.3.0' (OS Error: File exists, errno =
# 17)". Flutter 3.44.2 no longer starts the fetch
# (https://github.com/flutter/flutter/pull/187384), so the script finds
# nothing to stop there. `smf create` stops the fetch that it leaves itself;
# this is for the commands that CI runs in the app after it.
#
# The fetch only fills a cache, and the build fetches what is missing. The
# script finds it by the directory of its packages in build/ of the app, so
# it leaves the fetches of other apps alone. xcodebuild ends what it started
# once it gets SIGTERM, mostly in less than a second; what still runs after
# 10 seconds gets SIGKILL. tools/stop_swift_package_fetch_test.dart tests the
# script.
set -euo pipefail

# As an extended regular expression, which pgrep takes. pgrep compares the
# bytes of a path, while ps prints those of other scripts than Latin escaped
# in some locales.
directory="$(pwd -P | sed 's/[][\.*^$+?(){}|]/\\&/g')"
fetch="-clonedSourcePackagesDirPath $directory/build/ios/SourcePackages .*-resolvePackageDependencies"

if ! pgrep -f -- "$fetch" > /dev/null; then
  exit 0
fi
echo "Stopping the fetch of Swift packages that an earlier flutter command left running for the app in $PWD."
pkill -TERM -f -- "$fetch" || true
for _ in $(seq 50); do
  if ! pgrep -f -- "$fetch" > /dev/null; then
    exit 0
  fi
  sleep 0.2
done
echo "::warning::The fetch of Swift packages did not end in 10 s after SIGTERM, so it gets SIGKILL."
pkill -KILL -f -- "$fetch" || true
