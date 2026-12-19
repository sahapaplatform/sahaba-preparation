#!/usr/bin/env bash
# بناء تطبيق الاستقبال لـCloudflare Pages.
#
# نفس أمر البناء اللي في الـCI وFirebase/Vercel: flutter build web --release --web-content-hash.
# الافتراضيات في الكود هي الإنتاج، فمفيش dart-defines مطلوبة.
# Cloudflare Pages بتحط الـcommit في CF_PAGES_COMMIT_SHA، فبنختم version.json بيه (§١٥).
set -euo pipefail

FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"
SDK_DIR="${FLUTTER_SDK_DIR:-$PWD/.flutter-sdk}"
export PUB_CACHE="${PUB_CACHE:-$PWD/.pub-cache}"

if [ ! -x "$SDK_DIR/bin/flutter" ]; then
  echo "== تنزيل Flutter $FLUTTER_VERSION =="
  rm -rf "$SDK_DIR"
  git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$SDK_DIR"
fi

export PATH="$SDK_DIR/bin:$PATH"
flutter --version
flutter pub get

defines=()
if [ -n "${SUPABASE_URL:-}" ]; then defines+=("--dart-define=SUPABASE_URL=$SUPABASE_URL"); fi

flutter build web --release --web-content-hash ${defines[@]+"${defines[@]}"} -o dist

entry="$(ls dist/main.dart.*.js 2>/dev/null | head -1)"
if [ -z "$entry" ]; then
  echo "::error::مفيش dist/main.dart.<hash>.js — البناء مش بالـweb-content-hash"
  exit 1
fi
echo "entrypoint: $entry ($(du -h "$entry" | cut -f1))"

# §١٥: إثبات إن اللايف على كوميت main.
if [ -n "${CF_PAGES_COMMIT_SHA:-}" ] && [ -f dist/version.json ] && command -v python3 >/dev/null 2>&1; then
  python3 - "$CF_PAGES_COMMIT_SHA" <<'STAMP'
import datetime, json, sys
p = 'dist/version.json'
d = json.load(open(p, encoding='utf-8'))
d['git_sha'] = sys.argv[1]
d['deployed_at'] = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
json.dump(d, open(p, 'w', encoding='utf-8'), ensure_ascii=False)
STAMP
  echo "version.json: $(cat dist/version.json)"
fi
