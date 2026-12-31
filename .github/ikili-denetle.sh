#!/usr/bin/env bash
# COMPLIANCE.md'deki özetleri depodaki hazır ikili dosyalarla karşılaştırır.
set -euo pipefail
cd "$(dirname "$0")/.."
sayi=0
while read -r ad ozet; do
  case $ad in
    app/*) yol=$ad ;;
    padroid/*) yol=app/android/app/src/main/assets/$ad ;;
    *) yol=app/android/app/src/main/jniLibs/arm64-v8a/$ad ;;
  esac
  echo "$ozet  $yol" | sha256sum -c
  sayi=$((sayi + 1))
done < <(sed -nE 's/^\| `([^`]+)` \| `([0-9a-f]{64})` \|$/\1 \2/p' COMPLIANCE.md)
[ "$sayi" -ge 8 ]
