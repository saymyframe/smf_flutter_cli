# Checks of a build for the App Store, an archive of the flavor prod that
# Xcode signs: each stops the build while the app is not ready to ship, with a
# line "error: <what to change>". They run on no other build, such as one for
# the simulator or flutter build ipa --no-codesign. The first build phase of
# the Runner target, "Check a build for the App Store", runs this file.
if [ "$CONFIGURATION" = "Release-prod" ] && [ "$ACTION" = install ] && [ "$CODE_SIGNING_ALLOWED" != NO ]; then
  :
{{{smf_app_entry__ios_store_checks}}}
fi
