#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
#
# Refreshes the reflector list bundled with the app (APP-51): downloads the
# published host file and replaces the committed copy, verbatim, only if it
# looks whole. Run before a release, and commit the result.
set -eu

url=https://m17-project.github.io/hostfiles/M17Hosts.json
dest="$(dirname "$0")/../Sources/Currawong/M17Hosts.json"
new="$(mktemp)"
trap 'rm -f "$new"' EXIT

curl -fsS --max-time 60 -o "$new" "$url"
python3 -I - "$new" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as file:
    listing = json.load(file)
count = len(listing["reflectors"])
if count < 100:
    sys.exit(f"only {count} reflectors: keeping the old copy")
print(f"{count} reflectors, generated {listing['_metadata']['generated']}")
PY
cat "$new" > "$dest"
echo "Refreshed Sources/Currawong/M17Hosts.json. Run the tests, then commit it."
