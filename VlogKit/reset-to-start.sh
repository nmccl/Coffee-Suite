#!/bin/sh
# Swaps the app's Swift files for the blank Xcode template, ready to record BuildAlong.md.
# The finished app stays safe in VlogKit/Finished (restore with restore-finished.sh).
set -e
cd "$(dirname "$0")/.."
SRC="Coffee Suite"

if [ "$(ls VlogKit/Finished/*.swift.txt 2>/dev/null | wc -l)" -lt 10 ]; then
    echo "VlogKit/Finished looks incomplete; refusing to reset." >&2
    exit 1
fi

printf "This replaces every .swift file in '%s' with the blank template. Continue? [y/N] " "$SRC"
read answer
[ "$answer" = "y" ] || { echo "Cancelled."; exit 0; }

rm -f "$SRC"/*.swift
for file in VlogKit/Start/*.swift.txt; do
    cp "$file" "$SRC/$(basename "$file" .txt)"
done
echo "Reset to the template. Open ContentView.swift in Xcode and start at Step 1."
