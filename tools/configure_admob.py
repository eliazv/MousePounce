#!/usr/bin/env python3
"""Opt-in store build setup; run on a separate local branch after license review.
No IDs are fabricated, and no advertising SDK is added to the default branch.
"""
from pathlib import Path
import argparse
import plistlib
import re
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ios-app-id", required=True)
    parser.add_argument("--android-app-id", required=True)
    parser.add_argument("--confirmed-license-and-privacy-review", action="store_true")
    args = parser.parse_args()
    if not args.confirmed_license_and_privacy_review:
        parser.error("Review GPLv3 compatibility, proprietary SDK distribution and privacy obligations first.")
    for value in (args.ios_app_id, args.android_app_id):
        if not re.fullmatch(r"ca-app-pub-\d{16}~\d{10}", value):
            parser.error("Use an AdMob application ID (with ~), not an ad unit ID.")
    pub = ROOT / "pubspec.yaml"
    text = pub.read_text()
    if "google_mobile_ads:" not in text:
        anchor = "  in_app_review: ^2.0.12"
        if anchor not in text:
            parser.error("Unexpected pubspec; add google_mobile_ads manually.")
        text = text.replace(anchor, anchor + "\n  google_mobile_ads: ^9.2.0")
    manifest = ROOT / "android/app/src/main/AndroidManifest.xml"
    namespace = "http://schemas.android.com/apk/res/android"
    ET.register_namespace("android", namespace)
    attr = lambda name: "{"+namespace+"}"+name
    tree = ET.parse(manifest)
    root = tree.getroot()
    application = root.find("application")
    if application is None:
        parser.error("Missing Android application element.")
    if not any(x.get(attr("name")) == "android.permission.INTERNET" for x in root.findall("uses-permission")):
        root.insert(0, ET.Element("uses-permission", {attr("name"):"android.permission.INTERNET"}))
    for name,value in {
        "com.google.android.gms.ads.APPLICATION_ID":args.android_app_id,
        "com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT":"true",
    }.items():
        element = next((x for x in application.findall("meta-data") if x.get(attr("name"))==name), None)
        if element is None:
            element=ET.SubElement(application,"meta-data",{attr("name"):name})
        element.set(attr("value"),value)
    info = ROOT / "ios/Runner/Info.plist"
    with info.open("rb") as stream:
        plist=plistlib.load(stream)
    plist["GADApplicationIdentifier"]=args.ios_app_id
    plist["GADDelayAppMeasurementInit"]=True
    entry = ROOT / "lib/admob_main.dart"
    template=(ROOT / "integrations/admob/admob_main.dart.template").read_text()
    pub.write_text(text)
    ET.indent(tree, space="    ")
    tree.write(manifest, encoding="utf-8", xml_declaration=True)
    with info.open("wb") as stream:
        plistlib.dump(plist,stream,sort_keys=False)
    entry.write_text(template)
    print("Configured optional entry point. Run flutter pub get, then flutter run -t lib/admob_main.dart --flavor std (Android).")
    print("Debug uses test banners; release needs SLAPCARDS_ADS=true and real ad unit defines. Never publish this SDK build as F-Droid.")
if __name__=="__main__":
    main()
