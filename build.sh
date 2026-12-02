#!/usr/bin/env bash
# Vercel build: install Flutter SDK, build the merchant web app into dist/.
set -euo pipefail

FLUTTER_VERSION="3.50.1"
SDK=/tmp/flutter

if [ ! -x "$SDK/bin/flutter" ]; then
  command -v xz >/dev/null 2>&1 || { dnf install -y xz 2>/dev/null || yum install -y xz 2>/dev/null || true; }
  curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" -o /tmp/flutter.tar.xz
  tar -xJf /tmp/flutter.tar.xz -C /tmp
fi

git config --global --add safe.directory /tmp/flutter 2>/dev/null || true
export PATH="$SDK/bin:$PATH"

flutter config --no-analytics >/dev/null
flutter --version
flutter pub get
flutter build web --release --no-web-resources-cdn -o dist

{
  echo "built_by=vercel"
  echo "git_sha=${VERCEL_GIT_COMMIT_SHA:-unknown}"
  date -u '+built_at=%Y-%m-%dT%H:%M:%SZ'
} > dist/build-info.txt
