#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
#
# Generates the project for a CI job, with the library version Xcode Cloud uses.
#
# By default it installs the committed pin, `ci_scripts/Package.resolved`, so CI
# tests the versions that ship. With LIBRARY_REF set to a swift-hamvoip branch it
# builds against that branch instead, to try a library change before it is
# released. That edits project.yml in the runner's checkout only.

set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

command -v xcodegen >/dev/null 2>&1 || brew install xcodegen

if [[ -n "${LIBRARY_REF:-}" ]]; then
    python3 - <<'PY'
import json, os, re
source = open("project.yml").read()
pattern = r"(url: https://github\.com/cpmpercussion/swift-hamvoip\n\s+)from: \S+"
# A JSON string is a valid YAML one, so no branch name can change the structure.
branch = "branch: " + json.dumps(os.environ["LIBRARY_REF"])
source, count = re.subn(pattern, lambda m: m.group(1) + branch, source)
if count != 1:
    raise SystemExit("project.yml: could not find the swift-hamvoip dependency")
open("project.yml", "w").write(source)
PY
    xcodegen generate
    echo "Building against swift-hamvoip branch ${LIBRARY_REF}"
else
    xcodegen generate
    swiftpm=Currawong.xcodeproj/project.xcworkspace/xcshareddata/swiftpm
    mkdir -p "$swiftpm"
    cp ci_scripts/Package.resolved "$swiftpm/Package.resolved"
fi
