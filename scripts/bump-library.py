#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Moves the app to a released version of swift-hamvoip, without Xcode.

    scripts/bump-library.py 0.8.2

Updates the version in project.yml and README.md and the pin in
ci_scripts/Package.resolved. It needs only git and network access, so it works
where `make resolved` cannot. It does not recompute the library's own
dependencies: if a release changes those, CI fails to resolve, and the pin has
to come from `make resolved` on a Mac.
"""
import json
import pathlib
import re
import subprocess
import sys

URL = "https://github.com/cpmpercussion/swift-hamvoip"
ROOT = pathlib.Path(__file__).resolve().parent.parent


def tagged_commit(version):
    tag = f"refs/tags/v{version}"
    listing = subprocess.run(
        ["git", "ls-remote", URL, tag, tag + "^{}"],
        check=True, capture_output=True, text=True).stdout
    refs = {ref: sha for sha, ref in (line.split("\t") for line in listing.splitlines())}
    # An annotated tag has its own hash; the `^{}` entry is the commit.
    commit = refs.get(tag + "^{}") or refs.get(tag)
    if not commit:
        sys.exit(f"swift-hamvoip has no tag v{version}")
    return commit


def replaced(path, pattern, version):
    text = (ROOT / path).read_text()
    text, count = re.subn(pattern, lambda m: m.group(1) + version, text)
    if count != 1:
        sys.exit(f"{path}: expected one match for {pattern}, found {count}")
    return text


def main():
    if len(sys.argv) != 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
        sys.exit("usage: scripts/bump-library.py X.Y.Z")
    version = sys.argv[1]
    commit = tagged_commit(version)

    project = replaced("project.yml", rf"(url: {re.escape(URL)}\n\s+from: )\S+", version)
    readme = replaced("README.md", r"(badge/swift--hamvoip-)[\d.]+", version)
    readme, count = re.subn(r"(`from: )[\d.]+`", lambda m: f"{m.group(1)}{version}`", readme)
    if count != 1:
        sys.exit(f"README.md: expected one `from:` version, found {count}")

    pin_path = ROOT / "ci_scripts/Package.resolved"
    resolved = pin_path.read_text()
    state = next(p for p in json.loads(resolved)["pins"]
                 if p["identity"] == "swift-hamvoip")["state"]
    resolved = resolved.replace(state["revision"], commit)
    resolved = re.sub(
        rf'("revision" : "{commit}",\s+"version" : ")[^"]+',
        lambda m: m.group(1) + version, resolved)

    # Nothing is written until every file has been worked out.
    (ROOT / "project.yml").write_text(project)
    (ROOT / "README.md").write_text(readme)
    pin_path.write_text(resolved)
    print(f"swift-hamvoip {version} at {commit}. Update the comment in project.yml too.")


main()
