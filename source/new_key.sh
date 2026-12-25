#!/bin/bash
# Makes a private signing key for the game and prints the three values for GitHub:
# repository > Settings > Secrets and variables > Actions > New repository secret.
# Run it on your own computer (needs Java). Keep the file and the password: without them no update is possible.
set -e
F=${1:-ma-soeur-release.keystore}
[ -e "$F" ] && { echo "$F already exists, nothing was changed."; exit 1; }
P=$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 28)
keytool -genkeypair -keystore "$F" -storetype PKCS12 -alias masoeur -keyalg RSA -keysize 4096 -validity 11000 -storepass "$P" -keypass "$P" -dname "CN=Ma Soeur la Lune"
echo; echo "ANDROID_KEY_ALIAS"; echo "masoeur"
echo; echo "ANDROID_KEYSTORE_PASSWORD"; echo "$P"
echo; echo "ANDROID_KEYSTORE_B64"; base64 -w0 "$F" 2>/dev/null || base64 -i "$F"; echo
