#!/usr/bin/env python3
"""One-time setup for the Android + iOS folders.

Run from the `app` folder:
    python3 tool/setup_platforms.py

What it does:
 1. `flutter create .` -> generates the android/ and ios/ folders (your lib/ code stays)
 2. Android: allows camera + plain http to your local server
 3. iOS:     adds the camera / photo library texts + allows http to your local server

Safe to run again: it skips changes that are already there.
"""
import re
import shutil
import subprocess
import sys
from pathlib import Path

APP = Path(__file__).resolve().parent.parent
MANIFEST = APP / "android/app/src/main/AndroidManifest.xml"
PLIST = APP / "ios/Runner/Info.plist"

IOS_KEYS = """	<key>NSCameraUsageDescription</key>
	<string>Runway Duel uses the camera to photograph your outfit. Your face is removed before anything is saved.</string>
	<key>NSPhotoLibraryUsageDescription</key>
	<string>Pick a full-body outfit photo from your gallery.</string>
	<key>NSAppTransportSecurity</key>
	<dict>
		<key>NSAllowsArbitraryLoads</key>
		<true/>
	</dict>
"""


def run_flutter_create() -> None:
    flutter = shutil.which("flutter")
    if flutter is None:
        sys.exit("Flutter is not installed or not on your PATH. Install it first: https://docs.flutter.dev/get-started/install")
    subprocess.run(
        [flutter, "create", ".", "--project-name", "runway_duel", "--org", "com.runwayduel",
         "--platforms", "android,ios"],
        cwd=APP, check=True,
    )


def patch_android_manifest(text: str) -> str:
    if "android.permission.CAMERA" not in text:
        text = text.replace(
            "<application",
            '<uses-permission android:name="android.permission.CAMERA" />\n'
            '    <uses-permission android:name="android.permission.INTERNET" />\n    <application',
            1,
        )
    if "usesCleartextTraffic" not in text:
        text = re.sub(r"<application(\s)", r'<application\n        android:usesCleartextTraffic="true"\1', text, count=1)
    return text


def patch_info_plist(text: str) -> str:
    if "NSCameraUsageDescription" in text:
        return text
    # insert right after the first <dict>
    return text.replace("<dict>\n", "<dict>\n" + IOS_KEYS, 1)


def main() -> None:
    run_flutter_create()

    MANIFEST.write_text(patch_android_manifest(MANIFEST.read_text(encoding="utf-8")), encoding="utf-8")
    print("✓ Android: camera permission + http to local server")

    PLIST.write_text(patch_info_plist(PLIST.read_text(encoding="utf-8")), encoding="utf-8")
    print("✓ iOS: camera + photo library texts + http to local server")

    # flutter create adds its own counter-app test; ours lives in test/widget_test.dart already
    print("\nDone! Next:  flutter pub get  and  flutter run --dart-define=API_BASE=http://<your-ip>:8000")


if __name__ == "__main__":
    main()
