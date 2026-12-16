#!/usr/bin/env python3
"""Keeps the playtest build name (MAVERICK_VERSION) honest.

Every build pushed to playtest gets its own snapshot number, so a bug report that names
"26.1-snapshot-14" points at exactly one build.

    python3 tools/maverick/build_version.py next    # write the next snapshot number into version.dm
    python3 tools/maverick/build_version.py check   # fail if HEAD's name is stale or used before

Run "next" as the last step of a playtest build, after every merge, then commit it.
CI runs "check" on every push to playtest and project/playtest-ci.
"""
import re
import subprocess
import sys

VERSION_FILE = "code/__DEFINES/~~~maverick_defines/version.dm"
DEFINE = re.compile(r'^#define MAVERICK_VERSION "([^"]+)"', re.M)
SNAPSHOT = re.compile(r"^(\d+\.\d+)-snapshot-(\d+)$")
# Changes here do not change the game, so they do not need a new build name.
IGNORED = re.compile(r"(\.md$|^maverick/notes/|^\.github/)")


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def version_at(commit):
    try:
        text = git("show", f"{commit}:{VERSION_FILE}")
    except subprocess.CalledProcessError:
        return None
    match = DEFINE.search(text)
    return match.group(1) if match else None


def introductions():
    """(commit, version) for each commit that changed the version, newest first."""
    found = []
    for commit in git("rev-list", "HEAD", "--", VERSION_FILE).split():
        version = version_at(commit)
        parent = git("rev-list", "--parents", "-n", "1", commit).split()[1:2]
        before = version_at(parent[0]) if parent else None
        if version and version != before:
            found.append((commit, version))
    return found


def check():
    current = version_at("HEAD")
    if not current:
        sys.exit(f"Could not read MAVERICK_VERSION from {VERSION_FILE}")
    intros = introductions()
    uses = [commit for commit, version in intros if version == current]
    if len(uses) > 1:
        sys.exit(f"{current} names more than one build ({', '.join(c[:7] for c in uses)}). "
                 "Run tools/maverick/build_version.py next and commit it.")
    if not uses:
        sys.exit(f"Could not find the commit that set {current}. Is the checkout shallow?")
    changed = [path for path in git("diff", "--name-only", uses[0], "HEAD").split() if not IGNORED.search(path)]
    if changed:
        sys.exit(f"{current} was set at {uses[0][:7]}, but the game changed after it "
                 f"({', '.join(changed[:5])}{'...' if len(changed) > 5 else ''}). "
                 "Run tools/maverick/build_version.py next as the last step and commit it.")
    print(f"{current} names exactly one build ({uses[0][:7]}).")


def next_snapshot():
    current = version_at("HEAD")
    match = SNAPSHOT.match(current or "")
    if not match:
        sys.exit(f"{current} is not a snapshot. Set the next drop's first snapshot by hand, like 26.2-snapshot-1.")
    drop = match.group(1)
    used = [int(m.group(2)) for _, v in introductions() if (m := SNAPSHOT.match(v)) and m.group(1) == drop]
    new = f"{drop}-snapshot-{max(used + [int(match.group(2))]) + 1}"
    with open(VERSION_FILE, encoding="utf-8") as handle:
        text = handle.read()
    with open(VERSION_FILE, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(DEFINE.sub(f'#define MAVERICK_VERSION "{new}"', text))
    print(new)


if __name__ == "__main__":
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command == "check":
        check()
    elif command == "next":
        next_snapshot()
    else:
        sys.exit(__doc__)
