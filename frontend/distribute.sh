#!/usr/bin/env bash
set -euo pipefail

# Firebase App Distribution configuration
FIREBASE_APP_ID="1:462216935783:android:1bfc6b0e78f6e2460f17c2"
TESTER_GROUP="doomcoders" # Display name: DoomCoders
APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
RELEASE_NOTES="${1:-Civic Connect Android release build}"

echo "==> Cleaning Flutter build artifacts..."
flutter clean

echo "==> Fetching Flutter dependencies..."
flutter pub get

echo "==> Building release APK..."
flutter build apk --release

if [[ ! -f "$APK_PATH" ]]; then
  echo "Error: APK not found at $APK_PATH" >&2
  exit 1
fi

echo "==> Uploading APK to Firebase App Distribution (group: $TESTER_GROUP)..."
firebase appdistribution:distribute "$APK_PATH" \
  --app "$FIREBASE_APP_ID" \
  --groups "$TESTER_GROUP" \
  --release-notes "$RELEASE_NOTES"

echo "==> Distribution complete!"
