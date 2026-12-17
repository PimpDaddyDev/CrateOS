#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="/mnt/storage/media/special_sauce"

find "$TARGET_DIR" -mindepth 1 -maxdepth 1 -type d | while read -r dir; do
    nfo="$dir/tvshow.nfo"
    if [[ ! -f "$nfo" ]]; then
        title=$(basename "$dir")
        cat << XML > "$nfo"
<?xml version="1.0" encoding="utf-8" standalone="yes"?>
<tvshow>
  <title>${title}</title>
  <mpaa>XXX</mpaa>
  <tag>XXX</tag>
</tvshow>
XML
    elif ! grep -q "<mpaa>XXX</mpaa>" "$nfo"; then
        sed -i 's|</tvshow>|  <mpaa>XXX</mpaa>\n  <tag>XXX</tag>\n</tvshow>|' "$nfo"
    fi
done
