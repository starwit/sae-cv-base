#!/usr/bin/env python3
"""Prepare a release: bump VERSION and turn the changelog's Unreleased section into a version section.

Usage: scripts/prepare_release.py <patch|minor|major> [--notes release-notes.md] [--date YYYY-MM-DD]

- Fails if the "## [Unreleased]" section of CHANGELOG.md is empty.
- Writes the new version to VERSION.
- Renames the Unreleased section to "## [X.Y.Z] - <date>" and adds a fresh, empty Unreleased section above it.
- Updates the link references at the bottom of the changelog.
- Writes the section's content to the notes file (used as GitHub release notes).
- Prints the new version on stdout (nothing else).
"""
import argparse
import datetime
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPO_URL = "https://github.com/starwit/sae-cv-base"
UNRELEASED_HEADING = re.compile(r"^## \[Unreleased\][^\n]*\n", re.MULTILINE)
NEXT_SECTION = re.compile(r"^## ", re.MULTILINE)
LINK_REFS = re.compile(r"^\[[^\]]+\]: \S+\s*$", re.MULTILINE)


def bump(version: str, part: str) -> str:
    match = re.fullmatch(r"(\d+)\.(\d+)\.(\d+)", version)
    if not match:
        raise SystemExit(f"VERSION is not a plain semantic version: {version!r}")
    major, minor, patch = (int(x) for x in match.groups())
    if part == "major":
        return f"{major + 1}.0.0"
    if part == "minor":
        return f"{major}.{minor + 1}.0"
    return f"{major}.{minor}.{patch + 1}"


def cut_changelog(changelog: str, previous: str, version: str, date: str) -> tuple[str, str]:
    heading = UNRELEASED_HEADING.search(changelog)
    if not heading:
        raise SystemExit("CHANGELOG.md has no '## [Unreleased]' section")

    body_start = heading.end()
    next_section = NEXT_SECTION.search(changelog, body_start)
    link_refs = LINK_REFS.search(changelog, body_start)
    candidates = [m.start() for m in (next_section, link_refs) if m]
    body_end = min(candidates) if candidates else len(changelog)

    notes = changelog[body_start:body_end].strip()
    if not notes:
        raise SystemExit("The '## [Unreleased]' section of CHANGELOG.md is empty: describe the changes first")

    new_sections = f"## [Unreleased]\n\n## [{version}] - {date}\n\n{notes}\n\n"
    result = changelog[: heading.start()] + new_sections + changelog[body_end:].lstrip("\n")

    # Link references: [Unreleased] compares against the new tag; the new version compares against the previous one
    result = re.sub(r"^\[Unreleased\]: .*$\n?", "", result, flags=re.MULTILINE)
    refs = f"[Unreleased]: {REPO_URL}/compare/{version}...HEAD\n"
    if re.search(rf"^\[{re.escape(previous)}\]: ", result, re.MULTILINE):
        refs += f"[{version}]: {REPO_URL}/compare/{previous}...{version}\n"
    else:
        refs += f"[{version}]: {REPO_URL}/releases/tag/{version}\n"
    first_ref = LINK_REFS.search(result)
    if first_ref:
        result = result[: first_ref.start()] + refs + result[first_ref.start():]
    else:
        result = result.rstrip("\n") + "\n\n" + refs
    return result, notes + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("part", choices=["patch", "minor", "major"])
    parser.add_argument("--notes", default="release-notes.md", help="where to write the release notes")
    parser.add_argument("--date", default=datetime.date.today().isoformat(), help="release date (default: today)")
    parser.add_argument("--root", type=Path, default=ROOT, help=argparse.SUPPRESS)
    args = parser.parse_args()

    version_file = args.root / "VERSION"
    changelog_file = args.root / "CHANGELOG.md"

    previous = version_file.read_text().strip()
    version = bump(previous, args.part)
    changelog, notes = cut_changelog(changelog_file.read_text(), previous, version, args.date)

    changelog_file.write_text(changelog)
    version_file.write_text(version + "\n")
    Path(args.notes).write_text(notes)
    print(version)
    return 0


if __name__ == "__main__":
    sys.exit(main())
