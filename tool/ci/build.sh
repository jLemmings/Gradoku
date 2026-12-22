#!/usr/bin/env bash
# Builds one platform with the version and build info the app shows in About.
# Usage: build.sh <platform> [extra flutter build arguments]
set -euo pipefail
platform=$1
shift
flutter build "$platform" --release \
  --build-name "$VERSION" \
  --build-number "$BUILD_NUMBER" \
  --dart-define "GRADOKU_CHANNEL=$CHANNEL" \
  --dart-define "GRADOKU_VERSION=$VERSION" \
  --dart-define "GIT_BRANCH=$BRANCH" \
  --dart-define "GIT_SHA=${GITHUB_SHA::7}" \
  "$@"
