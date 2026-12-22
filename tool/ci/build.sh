#!/usr/bin/env bash
# Builds one platform with the version and build info the app shows in About.
# Usage: build.sh <platform> [extra flutter build arguments]
set -euo pipefail
platform=$1
shift
flutter build "$platform" --release \
  --build-name "$GRADOKU_VERSION" \
  --build-number "$GRADOKU_BUILD_NUMBER" \
  --dart-define "GRADOKU_CHANNEL=$GRADOKU_CHANNEL" \
  --dart-define "GRADOKU_VERSION=$GRADOKU_VERSION" \
  --dart-define "GIT_BRANCH=$GRADOKU_BRANCH" \
  --dart-define "GIT_SHA=${GITHUB_SHA::7}" \
  "$@"
