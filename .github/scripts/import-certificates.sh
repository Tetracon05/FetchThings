#!/bin/bash
# Imports signing certificates into a temporary keychain for the release workflow.
#
# Usage: import-certificates.sh "<base64 p12>:<password>" ...
# Needs KEYCHAIN_PASSWORD and RUNNER_TEMP. The keychain is $RUNNER_TEMP/build.keychain-db; the workflow deletes it at
# the end of the job. Passwords are passed through the environment of this process only, never on a command line that
# other processes could list.
set -euo pipefail

keychain="$RUNNER_TEMP/build.keychain-db"
security create-keychain -p "$KEYCHAIN_PASSWORD" "$keychain"
security set-keychain-settings -lut 21600 "$keychain" # stay unlocked for the job (6 hours)
security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$keychain"

for entry in "$@"; do
  p12="${entry%%:*}"
  password="${entry#*:}"
  if [[ -z "$p12" ]]; then
    echo "::error::A certificate secret is empty"
    exit 1
  fi
  file="$RUNNER_TEMP/cert-$RANDOM.p12"
  printf '%s' "$p12" | base64 --decode > "$file"
  security import "$file" -k "$keychain" -P "$password" -T /usr/bin/codesign -T /usr/bin/productbuild -T /usr/bin/security
  rm -f "$file"
done

# Let codesign and productbuild use the keys without a prompt, and put the keychain first in the search list.
security set-key-partition-list -S apple-tool:,apple: -s -k "$KEYCHAIN_PASSWORD" "$keychain" > /dev/null
existing=$(security list-keychains -d user | tr -d '"')
# shellcheck disable=SC2086
security list-keychains -d user -s "$keychain" $existing
security find-identity -v "$keychain" | sed -E 's/[0-9A-F]{40}/<hash>/'
