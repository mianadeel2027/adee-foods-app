#!/usr/bin/env bash
# Creates android/key.properties and the keystore used to sign the release APK.
# If the repo secrets KEYSTORE_BASE64 and KEYSTORE_PASSWORD exist, the same key is reused on every build
# (so new versions install over old ones). Otherwise a temporary key is generated for this build only.
set -euo pipefail
cd android/app
if [ -n "${KEYSTORE_BASE64:-}" ] && [ -n "${KEYSTORE_PASSWORD:-}" ]; then
  echo "$KEYSTORE_BASE64" | base64 -d > release.jks
  PASS="$KEYSTORE_PASSWORD"
else
  echo "No signing secrets found - generating a temporary key for this build"
  PASS="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 20)"
  keytool -genkeypair -v -keystore release.jks -alias adeefoods -keyalg RSA -keysize 2048 -validity 10000 \
    -storepass "$PASS" -keypass "$PASS" -dname "CN=Adee Foods, O=Adee Foods, C=PK" >/dev/null 2>&1
fi
cd ../..
{
  echo "storePassword=$PASS"
  echo "keyPassword=$PASS"
  echo "keyAlias=adeefoods"
  echo "storeFile=release.jks"
} > android/key.properties
