# Android export / CI

The handoff is source code, not a generated APK. The test environment did not contain Android SDK or matching Godot export templates. No release or debug APK has been produced or tested.

## Option A — an export-capable computer

1. Use Godot 4.8 and its exact matching export templates; install Android SDK and compatible Java JDK according to Godot's Android export guide.
2. Configure the Android SDK and Java SDK in Godot Editor Settings.
3. Open Project → Export and inspect the included **Android** preset. The example package is `com.runecircuit.shardbound`; change it if you need a different owned application ID.
4. Use debug export for local testing. Set up a private, persistent release keystore in CI for publishing (never commit keystore or passwords).
5. Export a debug APK, install on an ARM64 phone and verify landscape, app restart, multi-touch, text clipping, pause/resume, frame pacing and save state before shipping.
6. With an appropriate editor and configured SDK/templates, the CLI command is:

```sh
mkdir -p build
godot --headless --path . --export-debug Android build/Rune-Circuit-0.1.0-debug.apk
```

## Option B — Android-only development

Upload the extracted project to a GitHub repository. The included Actions workflow downloads an engine release on a Linux hosted runner, imports the project and runs headless tests on push or manual request. The workflow itself is unexecuted in this handoff.

The project also includes **Build Android debug APK**, a manually triggered workflow. It installs the engine, matching export templates, JDK 17, and SDK platform/build tools; then validates, exports and verifies the signature before uploading an APK. This workflow is a supplied but untested CI configuration. If a release/SDK asset changes, adjust the version pins to match the installed engine.

For debug updates, optionally create a standard debug keystore (alias androiddebugkey, store/key password android) in a trusted environment, encode that file with base64, and store it as a repository secret named ANDROID_DEBUG_KEYSTORE_B64. Without that secret, the workflow generates a temporary key and a newer build cannot update an older differently signed APK. Never expose the key in the repository or logs. Production publishing needs a separate persistent protected release key and release export settings.

Official setup reference: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html

The headless tests can detect game-logic and input-dispatch flaws but do not establish actual Android hardware performance, compatibility, or visual correctness.
