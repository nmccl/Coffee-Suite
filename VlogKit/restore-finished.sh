#!/bin/sh
# Puts the finished app back from VlogKit/Finished.
set -e
cd "$(dirname "$0")/.."
SRC="Coffee Suite"

rm -f "$SRC"/*.swift
for file in VlogKit/Finished/*.swift.txt; do
    cp "$file" "$SRC/$(basename "$file" .txt)"
done
echo "Finished app restored."
