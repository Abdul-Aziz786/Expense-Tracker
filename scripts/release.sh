#!/usr/bin/env bash
# Clean release build or run for Android (always starts with flutter clean).
#   scripts/release.sh build [extra flutter args]   -> build/app/outputs/flutter-apk/app-release.apk
#   scripts/release.sh run   [extra flutter args]   -> install and launch on a device (-d <id> to pick one)
# Uses .env for Supabase config when present; without it the app is guest-only.
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${1:-}"
case "$mode" in
  build | run) shift ;;
  *) echo "usage: $0 build|run [flutter args]" >&2; exit 2 ;;
esac

defines=()
if [[ -f .env ]]; then
  defines=(--dart-define-from-file=.env)
else
  echo "note: no .env found, building guest-only (no cloud sync)" >&2
fi

flutter clean

if [[ "$mode" == build ]]; then
  flutter build apk --release "${defines[@]}" "$@"
else
  flutter run --release "${defines[@]}" "$@"
fi
