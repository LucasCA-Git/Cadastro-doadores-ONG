#!/usr/bin/env bash
set -euo pipefail
export CI=true

flutter_version=3.50.1
flutter_directory=".flutter-sdk/$flutter_version"

if [[ ! -x "$flutter_directory/bin/flutter" ]]; then
  git clone --quiet --depth 1 --branch "$flutter_version" \
    https://github.com/flutter/flutter.git "$flutter_directory"
  git -C "$flutter_directory" switch --quiet -c stable
fi

"$flutter_directory/bin/flutter" --no-version-check build web --release \
  --no-wasm-dry-run --no-web-resources-cdn --web-content-hash
