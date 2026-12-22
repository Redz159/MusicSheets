#!/usr/bin/env bash
# Builds the static site that hosts the AltStore source (source.json, landing
# page, icon) for one release. The release workflow deploys the result to
# GitHub Pages.
#
# Usage: tool/build_altstore_site.sh <version> <build> <ipa> <ipa-url> <site-url> <repo-url> <out-dir>
#   e.g. tool/build_altstore_site.sh 1.0.0 1 MusicSheets.ipa \
#          https://github.com/o/r/releases/download/v1.0.0/MusicSheets.ipa \
#          https://o.github.io/r https://github.com/o/r site
set -euo pipefail

if [ "$#" -ne 7 ]; then
  sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
fi

version=$1 build=$2 ipa=$3 ipa_url=$4 site_url=${5%/} repo_url=${6%/} out=$7
min_os=15.0

root="$(cd "$(dirname "$0")/.." && pwd)"
size=$(wc -c < "$ipa" | tr -d ' ')
date=$(date -u +%Y-%m-%d)

mkdir -p "$out"

jq \
  --arg version "$version" --arg build "$build" --arg date "$date" \
  --arg ipa_url "$ipa_url" --argjson size "$size" --arg min_os "$min_os" \
  --arg site_url "$site_url" \
  '
    .sourceURL = "\($site_url)/source.json"
    | .iconURL = "\($site_url)/icon.png"
    | .apps[0].iconURL = "\($site_url)/icon.png"
    | .apps[0].versions = [{
        version: $version,
        buildVersion: $build,
        date: $date,
        localizedDescription: "Version \($version)",
        downloadURL: $ipa_url,
        size: $size,
        minOSVersion: $min_os
      }]
  ' "$root/altstore/source.json" > "$out/source.json"

sed \
  -e "s|__VERSION__|$version|g" \
  -e "s|__SOURCE_URL__|$site_url/source.json|g" \
  -e "s|__REPO_URL__|$repo_url|g" \
  "$root/altstore/index.html" > "$out/index.html"

cp "$root/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png" "$out/icon.png"
