#!/usr/bin/env bash
set -euo pipefail
ROOT="${1:-.}"
QUALITY="${AUDIO_QUALITY:-1}"
size() { stat -c %s "$1"; }
keep_smaller() {
	if [ -s "$2" ] && [ "$(size "$2")" -lt "$(size "$1")" ]; then mv "$2" "$1"; else rm -f "$2"; fi
}
folders=()
for folder in "$ROOT/assets" "$ROOT/example_mods"; do [ -d "$folder" ] && folders+=("$folder"); done

if [ "${REMOVE_MP3:-0}" = "1" ]; then
	echo "Removing MP3 copies not used on Android..."
	find "${folders[@]}" -name '*.mp3' -delete
fi

echo "Optimizing audio..."
export QUALITY
find "${folders[@]}" -name '*.ogg' -not -path '*/exclude/*' -print0 |
	xargs -0 -r -n 1 -P "$(nproc)" bash -c '
		file="$0"
		tmp="${file%.ogg}.tmp.ogg"
		if ffmpeg -nostdin -v error -y -i "$file" -map 0:a:0 -c:a libvorbis -q:a "$QUALITY" "$tmp" && [ -s "$tmp" ] && [ "$(stat -c %s "$tmp")" -lt "$(stat -c %s "$file")" ]; then
			mv "$tmp" "$file"
		else
			rm -f "$tmp"
		fi'

echo "Optimizing videos..."
while IFS= read -r -d '' file; do
	tmp="${file%.mp4}.tmp.mp4"
	ffmpeg -nostdin -v error -y -i "$file" -c:v libx264 -preset slow -crf 28 -pix_fmt yuv420p -c:a aac -b:a 96k "$tmp" || rm -f "$tmp"
	keep_smaller "$file" "$tmp"
done < <(find "${folders[@]}" -name '*.mp4' -not -path '*/exclude/*' -print0)

if command -v pngquant >/dev/null; then
	echo "Optimizing images..."
	find "${folders[@]}" -name '*.png' -not -path '*/exclude/*' -not -path '*/noteColors/*' -print0 |
		xargs -0 -r -n 1 -P 4 sh -c 'pngquant --quality=80-98 --speed 1 --strip --skip-if-larger --force --output "$0" -- "$0" || true'
fi
echo "Done."
