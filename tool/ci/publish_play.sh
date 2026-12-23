#!/usr/bin/env bash
# Uploads an app bundle to Google Play and releases it on a track.
# Usage: PLAY_TOKEN=<access token> publish_play.sh <file.aab> <track> <version>
set -euo pipefail
bundle=$1
track=$2
version=$3
host=${PLAY_HOST:-https://androidpublisher.googleapis.com}
app=androidpublisher/v3/applications/ch.joshuahemmings.gradoku

# Prints the answer. On an error, prints Google's message and fails.
call() {
  local answer
  # The token goes in through a file descriptor to keep it out of the process list.
  if ! answer=$(curl --silent --show-error --fail-with-body --max-time 300 \
    --header @<(printf 'Authorization: Bearer %s' "$PLAY_TOKEN") "$@"); then
    # Not every error is JSON.
    { jq -er .error.message <<< "$answer" 2> /dev/null || printf '%s\n' "$answer"; } >&2
    return 1
  fi
  printf '%s' "$answer"
}

release_as() {
  jq -n --arg track "$track" --arg name "$version" --arg code "$code" --arg status "$1" \
    '{track: $track, releases: [{name: $name, versionCodes: [$code], status: $status}]}' |
    call --request PUT --header 'Content-Type: application/json' --data-binary @- \
      "$host/$app/edits/$edit/tracks/$track" > /dev/null
}

commit() {
  call --request POST --header 'Content-Length: 0' "$host/$app/edits/$edit:commit" > /dev/null
}

# Nothing changes on Google Play until the edit is committed.
edit=$(call --request POST --header 'Content-Type: application/json' --data '{}' "$host/$app/edits" | jq -er .id)
code=$(call --request POST --header 'Content-Type: application/octet-stream' --data-binary "@$bundle" \
  "$host/upload/$app/edits/$edit/bundles?uploadType=media" | jq -er .versionCode)

if error=$({ release_as completed && commit; } 2>&1); then
  echo "::notice::Released $version (version code $code) on the Google Play track \"$track\"."
elif [[ $error == *"status draft"* ]]; then
  # Google only takes drafts until the app has been published once.
  release_as draft
  commit
  echo "::warning::Uploaded $version as a draft, because the app has not been published yet. Roll it out in the Play Console."
else
  echo "::error::Google Play refused the release: $error"
  exit 1
fi
