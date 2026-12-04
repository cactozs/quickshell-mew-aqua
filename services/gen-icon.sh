#!/bin/sh
# Renders one launcher icon with NVIDIA's FLUX image model and writes a small
# PNG. Called by services/IconGen.qml:   gen-icon.sh "<prompt>" <out.png>
# The key comes from the environment, never from the file system.
set -eu

prompt=${1:?prompt missing}
out=${2:?output path missing}

key=${NVIDIA_API_KEY:-}
[ -n "$key" ] || { echo "NVIDIA_API_KEY is not set" >&2; exit 2; }

url=${ICON_API_URL:-https://ai.api.nvidia.com/v1/genai/black-forest-labs/flux-3-image-klein}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

jq -n --arg p "$prompt" \
    '{prompt: $p, width: 1024, height: 1024, steps: 50}' > "$tmp/request.json"

code=$(curl --silent --show-error --location --max-time 240 \
    --request POST --url "$url" \
    --header "Authorization: Bearer $key" \
    --header "Accept: application/json" \
    --header "Content-Type: application/json" \
    --data-binary @"$tmp/request.json" \
    --output "$tmp/response.json" \
    --write-out '%{http_code}') || { echo "curl failed" >&2; exit 3; }

if [ "$code" != "200" ]; then
    echo "http $code: $(head -c 400 "$tmp/response.json" | tr '\n' ' ')" >&2
    exit 4
fi

jq -r '.artifacts[0].base64 // .image // .images[0] // .data[0].b64_json // empty' \
    "$tmp/response.json" \
    | sed 's/^data:image\/[a-zA-Z]*;base64,//' \
    | base64 --decode > "$tmp/raw" || { echo "bad base64 in response" >&2; exit 5; }

[ -s "$tmp/raw" ] || { echo "no image in response" >&2; exit 5; }

mkdir -p "$(dirname "$out")"

# 1024px renders are ~1.5 MB each and the slot is 20px, so keep a small copy.
if command -v magick >/dev/null 2>&1; then
    magick "$tmp/raw" -resize 96x96 "$tmp/small.png" || cp "$tmp/raw" "$tmp/small.png"
    mv "$tmp/small.png" "$out"
else
    cp "$tmp/raw" "$out"
fi
