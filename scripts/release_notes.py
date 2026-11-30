"""Release notes for a tag, in the three shapes a release needs.

Run by each mod's release.yaml after checkout (full depth, tags fetched):

  python deps/cyberpunk_cmake/scripts/release_notes.py --tag v1.2.3 --repo-url https://github.com/owner/repo
      [--requirements requirements.md] [--github-body <file>]

Where the text comes from:
  - docs/releases/vX.Y.Z.md, written for players, when it exists. A prerelease tag (v1.2.3-rc.1) uses its
    version's file. Each item of a change section starts with a bold headline that says what changed
    ("**Fixed the black screen in the arcade game.** ..."); sections named Upgrading..., Known issues or
    Requirements are not changes.
  - Otherwise the feat, fix and perf commit subjects since the last full release.

What it writes:
  - --github-body: the GitHub release body. The notes as written (or the commits grouped under New, Fixes and
    Performance), a link to every commit since the last full release, then requirements.md.
  - GITHUB_OUTPUT (when set, else printed): version (the tag without the v), changelog (one plain line per change,
    for the Nexus Changelogs tab, which shows each line as an entry and renders no markdown) and description (the
    same lines as "* line" for the box under the file on Nexus, cut to fit; it cannot be edited after the upload).
    The description starts with the game version, from CYBERPUNK_2077_GAME_VERSION (set by the CMake configure
    step in CI), since the file's display name on Nexus has no versions in it.
"""

import argparse
import os
import re
import subprocess
import sys
import uuid

# The longest file description Nexus is assumed to take; not checked against the API (2026-11-27).
DESCRIPTION_LIMIT = 255
MORE = "* Full notes in the Changelogs tab"
NOT_CHANGES = ("upgrading", "known issues", "requirements")
GROUPS = (("feat", "New"), ("fix", "Fixes"), ("perf", "Performance"))


def git(*args):
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout.strip()


def previous_release(tag):
    """The last full release (no -rc or _ suffix) before tag, or None for the first one."""
    try:
        return git("describe", "--tags", "--abbrev=0", "--exclude", "*-*", "--exclude", "*_*", f"{tag}^")
    except subprocess.CalledProcessError:
        return None


def plain(text):
    """Markdown inline formatting to plain text: links to their text, no emphasis or code marks."""
    text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
    text = text.replace("**", "").replace("`", "")
    return re.sub(r"\s+", " ", text).strip()


def lines_from_notes(notes):
    """One line per top-level item of the change sections: its bold headline, or the whole item without one."""
    lines, changes = [], True
    for raw in notes.splitlines():
        heading = re.match(r"#{1,6}\s+(.*)", raw)
        if heading:
            changes = not heading.group(1).strip().lower().startswith(NOT_CHANGES)
            continue
        item = re.match(r"[-*]\s+(.*)", raw)  # top level only: nested items are indented
        if not changes or not item:
            continue
        bold = re.match(r"\*\*(.+?)\*\*", item.group(1))
        line = plain(bold.group(1) if bold else item.group(1)).rstrip(".:")
        if line:
            lines.append(line)
    return lines


def commits(previous, tag):
    """(type, subject) of the feat, fix and perf commits in previous..tag, oldest first."""
    span = f"{previous}..{tag}" if previous else tag
    out = []
    for subject in git("log", "--no-merges", "--reverse", "--format=%s", span).splitlines():
        m = re.match(r"(feat|fix|perf)(\([^)]*\))?!?:\s*(.+)", subject)
        if m:
            text = m.group(3).strip()
            out.append((m.group(1), text[:1].upper() + text[1:]))
    return out


def description(lines, game_version=None):
    """The game version (when known), then the lines as "* line", as many as fit in DESCRIPTION_LIMIT; MORE ends
    a list that had to be cut."""
    kept = [f"For game version {game_version}"] if game_version else []
    items = [f"* {line}" for line in lines]
    text = "\n".join(kept + items)
    if len(text) <= DESCRIPTION_LIMIT:
        return text
    for item in items:
        if len("\n".join(kept + [item, MORE])) > DESCRIPTION_LIMIT:
            break
        kept.append(item)
    return "\n".join(kept + [MORE])


def set_output(name, value):
    path = os.environ.get("GITHUB_OUTPUT")
    if not path:
        print(f"--- {name}\n{value}")
        return
    end = f"EOF_{uuid.uuid4().hex}"
    with open(path, "a", encoding="utf-8") as f:
        f.write(f"{name}<<{end}\n{value}\n{end}\n")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--tag", required=True)
    ap.add_argument("--repo-url", required=True, help="https://github.com/<owner>/<repo>, for the compare link")
    ap.add_argument("--requirements", default="requirements.md")
    ap.add_argument("--github-body", help="file to write the GitHub release body to")
    args = ap.parse_args()

    tag = args.tag
    version = tag[1:] if tag.startswith("v") else tag
    previous = previous_release(tag)
    notes_file = os.path.join("docs", "releases", re.split(r"[-_]", tag)[0] + ".md")

    if os.path.exists(notes_file):
        print(f"release notes: {notes_file}", file=sys.stderr)
        with open(notes_file, encoding="utf-8") as f:
            notes = f.read().strip()
        lines = lines_from_notes(notes)
    else:
        print(f"no {notes_file}: the feat, fix and perf commits since {previous or 'the start'}", file=sys.stderr)
        found = commits(previous, tag)
        lines = [subject for _, subject in found]
        sections = []
        for kind, title in GROUPS:
            items = [f"- {subject}" for k, subject in found if k == kind]
            if items:
                sections.append(f"## {title}\n\n" + "\n".join(items))
        notes = "\n\n".join(sections) or "No player-facing changes."
    if not lines:
        lines = ["Maintenance release"]

    if args.github_body:
        body = notes
        if previous:
            body += f"\n\n[Every commit since {previous}]({args.repo_url}/compare/{previous}...{tag})"
        if os.path.exists(args.requirements):
            with open(args.requirements, encoding="utf-8") as f:
                body += "\n\n" + f.read().strip()
        with open(args.github_body, "w", encoding="utf-8") as f:
            f.write(body + "\n")

    set_output("version", version)
    set_output("changelog", "\n".join(lines))
    set_output("description", description(lines, os.environ.get("CYBERPUNK_2077_GAME_VERSION")))


if __name__ == "__main__":
    main()
