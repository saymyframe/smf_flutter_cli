# Checks of a build for the App Store, an archive of the flavor prod that
# Xcode signs: each stops the build while the app is not ready to ship, with a
# line "error: <what to change>". They run on no other build, such as one for
# the simulator or flutter build ipa --no-codesign. The first build phase of
# the Runner target, "Check a build for the App Store", runs this file. By
# hand, on macOS or Linux, run it in the directory of the app:
#
#   CONFIGURATION=Release-prod ACTION=install CODE_SIGNING_ALLOWED=YES SRCROOT="$PWD/ios" /bin/sh ios/Runner/store_checks.sh
if [ "$CONFIGURATION" = "Release-prod" ] && [ "$ACTION" = install ] && [ "$CODE_SIGNING_ALLOWED" != NO ]; then
  if [ ! -f "$SRCROOT/Runner/Info.plist" ]; then
    echo "error: The checks of a build for the App Store find no app: set SRCROOT to the path of its directory ios."
    exit 1
  fi
{{{smf_app_entry__ios_store_checks}}}
fi
