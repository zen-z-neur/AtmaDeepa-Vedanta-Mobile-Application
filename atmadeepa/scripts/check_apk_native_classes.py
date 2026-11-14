"""Fail before installation when a Flutter APK omits startup/plugin classes."""
import argparse
import sys
import zipfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk")
    args = parser.parse_args()
    required = {
        "MainActivity": b"Lcom/atmadeep/atmadeep/MainActivity;",
        "sharing provider": b"Ldev/fluttercommunity/plus/share/ShareFileProvider;",
        "Firebase registrar": b"Lio/flutter/plugins/firebase/core/FlutterFirebaseCoreRegistrar;",
        "Google Mobile Ads plugin": b"Lio/flutter/plugins/googlemobileads/GoogleMobileAdsPlugin;",
    }
    found = set()
    with zipfile.ZipFile(args.apk) as apk:
        for name in apk.namelist():
            if name.startswith("classes") and name.endswith(".dex"):
                dex = apk.read(name)
                found.update(label for label, descriptor in required.items() if descriptor in dex)
    for label in required:
        print(f"{'PASS' if label in found else 'MISSING'}: {label}")
    return 0 if len(found) == len(required) else 1


if __name__ == "__main__":
    sys.exit(main())
