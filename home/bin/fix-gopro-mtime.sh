#!/bin/bash
# Set mtime of GoPro videos to their recording start time (MP4 creation_time).
#
# GoPro writes local time into creation_time but labels it as UTC ("Z"),
# so the "Z" is dropped and the value is interpreted as local time.
#
# Usage:
#   fix-gopro-mtime.sh                    # scan /run/media/$USER/*
#   fix-gopro-mtime.sh /run/media/me/SD   # mount point or DCIM/100GOPRO dir
set -euo pipefail
shopt -s nullglob nocaseglob

if [ $# -eq 0 ]; then
  set -- /run/media/"$USER"/*
fi

changed=0
for root in "$@"; do
  for f in "$root"/DCIM/*GOPRO/[!.]*.MP4 "$root"/[!.]*.MP4; do
    t=$(ffprobe -v error -show_entries format_tags=creation_time -of csv=p=0 "$f" || true)
    if [ -z "$t" ]; then
      echo "SKIP (no creation_time): $f"
      continue
    fi
    lt=$(echo "$t" | sed -E 's/T/ /; s/(\.[0-9]+)?Z$//')
    if [ "$(date -r "$f" '+%F %T')" = "$lt" ]; then
      continue
    fi
    touch -m -d "$lt" "$f"
    echo "FIX: $f -> $lt"
    changed=$((changed + 1))
  done
done

if [ "$changed" -gt 0 ] && command -v notify-send >/dev/null; then
  notify-send "GoPro" "Fixed mtime of $changed video(s)"
fi
