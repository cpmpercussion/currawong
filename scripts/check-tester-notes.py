#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Fails if a change alters the app without updating what testers are told.

    scripts/check-tester-notes.py              # this branch against origin/main
    scripts/check-tester-notes.py <base>

Every merge to `main` goes to testers with `TestFlight/WhatToTest.en-US.txt`, so
a change to the app's code, its project or its library version has to change that
file too. When a tester would notice nothing, say so in any commit of the change,
on a line of its own:

    Nothing to test: <why>

Only committed changes count. Also fails if the notes are 4000 characters or more.
"""
import pathlib
import re
import subprocess
import sys

NOTES = "TestFlight/WhatToTest.en-US.txt"
APP = ("Sources/", "project.yml", "ci_scripts/Package.resolved")
LIMIT = 4000


def git(*arguments):
    return subprocess.run(
        ["git", *arguments], check=True, capture_output=True, text=True).stdout


def main():
    base = sys.argv[1] if len(sys.argv) > 1 else "origin/main"
    root = pathlib.Path(git("rev-parse", "--show-toplevel").strip())

    length = len((root / NOTES).read_text(encoding="utf-8"))
    if length >= LIMIT:
        sys.exit(f"{NOTES} is {length} characters; keep it under {LIMIT}.")

    # Without rename detection, a file moved out of Sources/ still counts.
    changed = git("diff", "--name-only", "--no-renames", f"{base}...HEAD").splitlines()
    app = [path for path in changed if path.startswith(APP)]
    if not app or NOTES in changed:
        return
    messages = git("log", "--format=%B", f"{base}..HEAD")
    if re.search(r"^Nothing to test:[ \t]*\S", messages, re.MULTILINE | re.IGNORECASE):
        return
    sys.exit(
        f"This changes the app but not {NOTES}:\n"
        + "".join(f"  {path}\n" for path in app)
        + "Say there what a tester should try. If they would notice nothing, put\n"
        + "this line in a commit message:\n\n  Nothing to test: <why>")


if __name__ == "__main__":
    main()
