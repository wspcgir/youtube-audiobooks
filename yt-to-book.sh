#!/usr/bin/env bash

URL=$1
TITLE=$2
COOKIES=$3
SAFE_TITLE=$(echo "$TITLE" | tr '[:space:]' '_' | tr -cd '[:alnum:]_-')
TEMP_DIR="workdir_$SAFE_TITLE"

if [[ -z "$URL" || -z "$TITLE" ]]; then
    echo "Usage: ./yt-to-book.sh <playlist_url> <title> [cookies.txt]"
    exit 1
fi

COOKIE_ARG=""
if [[ -n "$COOKIES" && -f "$COOKIES" ]]; then
    COOKIE_ARG="--cookies $COOKIES"
fi

cleanup() {
    echo -e "\n\n[!] Interrupted. Files saved in $TEMP_DIR."
    exit 1
}
trap cleanup SIGINT SIGTERM

mkdir -p "$TEMP_DIR"

echo "--- Phase 1: Extracting Metadata ---"
yt-dlp $COOKIE_ARG --flat-playlist --print playlist_description "$URL" > "$TEMP_DIR/description.txt" 2>/dev/null

echo "--- Phase 2: Downloading (Stripping Internal Chapters) ---"
# Added --no-embed-chapters to prevent video timestamps from leaking in
yt-dlp $COOKIE_ARG -x --audio-format mp3 \
    --audio-quality 0 \
    --yes-playlist \
    --no-embed-chapters \
    --sponsorblock-remove all \
    --restrict-filenames \
    --download-archive "$TEMP_DIR/downloaded.txt" \
    --embed-thumbnail --add-metadata \
    -o "$TEMP_DIR/%(playlist_index)03d-%(title)s.%(ext)s" \
    "$URL"

echo "--- Phase 3: Merging (One Chapter Per Video) ---"
# Use --force-item-as-chapter to ensure 1 video = 1 chapter
if m4b-tool merge "$TEMP_DIR" \
    --output-file="${TITLE}.m4b" \
    --album="$TITLE" \
    --name="$TITLE" \
    --description="$(cat "$TEMP_DIR/description.txt")" \
    --force-item-as-chapter \
    --skip-cover; then
    
    rm -rf "$TEMP_DIR"
    echo "Success! Final file: ${TITLE}.m4b"
else
    echo "[!] Merging failed."
    exit 1
fi
