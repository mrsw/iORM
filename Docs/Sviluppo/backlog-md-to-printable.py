#!/usr/bin/env python3
"""Convert the markdown backlog of the open points into a printable, self-contained HTML report.

Usage:
    python backlog-md-to-printable.py [backlog.md] [-o output.html] [--title "..."]

Defaults: input Backlog-Aperto.md and output Backlog-Aperto.html, both in
the folder of this script.

Reads the tables of the markdown document: every "## X. Title" heading starts a group, every table
row "| X1 | text | M, G |" is an item (ID with an optional letter, text, sources: M = memory notes, G = git). The text of
a row becomes the title of the card (the bold part, or the first clause) and the description (the
rest, kept whole: nothing is dropped). Backticks become <code>, **x** <strong>, *x* <em>.

The page layout is the same used for the GitLab work items backlog: this script loads the page
template from gitlab-work-items-to-printable.py (same folder) and only adapts the texts that are
specific to GitLab work items. The check boxes are a personal reminder kept in the browser's
localStorage, under a key different from the GitLab one.

No third-party dependencies - stdlib only.
"""

import argparse
import html
import importlib.util
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True

HERE = Path(__file__).resolve().parent
DEFAULT_MD = HERE / "Backlog-Aperto.md"

SECTION_RE = re.compile(r"^##\s+([A-F])\.\s+(.*\S)\s*$")
ROW_RE = re.compile(r"^\|\s*([A-F]\d+[a-z]?)\s*\|\s*(.*?)\s*\|\s*([MG](?:,\s*[MG])*)\s*\|\s*$")
SOURCE_NAMES = {"M": "memoria", "G": "git"}
# Items drawn with the red border (real defects, as the "bug" ones of the GitLab backlog)
DEFECT_IDS = {"A1", "A3"}


def load_gitlab_template():
    path = HERE / "gitlab-work-items-to-printable.py"
    if not path.exists():
        sys.exit(f"Template script not found: {path}")
    spec = importlib.util.spec_from_file_location("gitlab_printable", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def inline(text):
    out = html.escape(text)
    out = re.sub(r"`([^`]+)`", r"<code>\1</code>", out)
    out = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", out)
    out = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", out)
    return out


def split_title(text):
    match = re.match(r"^\*\*(.+?)\*\*\s*(.*)$", text)
    if match:
        return match.group(1).rstrip(":. ").strip(), match.group(2).lstrip(": ").strip()

    match = re.match(r"^(.{6,110}?)(?:[:;]\s|\.\s|$)", text)
    if match:
        title, rest = match.group(1).strip().rstrip(":;. "), text[len(match.group(0)):].strip()
        if len(title) < 30:
            # too short to tell cards apart (e.g. "iORM (fork)"): extend to the next comma or parenthesis
            longer = re.match(r"^(.{30,110}?)(?:,\s|(?=\s\()|[:;]\s|\.\s|$)", text)
            if longer:
                return longer.group(1).strip().rstrip(":;. "), text[len(longer.group(0)):].strip()
        return title, rest

    # no delimiter within reach: cut at a word boundary and keep the whole remainder as description
    if len(text) <= 110:
        return text, ""
    cut = text.rfind(" ", 0, 100)
    return text[:cut].rstrip(",;: "), text[cut:].strip()


def read_items(md_path):
    items, section = [], None
    for line in md_path.read_text(encoding="utf-8").splitlines():
        heading = SECTION_RE.match(line)
        if heading:
            section = f"{heading.group(1)}. {heading.group(2)}"
            continue

        row = ROW_RE.match(line)
        if not (row and section):
            continue

        iid, text, sources = row.groups()
        title, rest = split_title(text)
        labels = [SOURCE_NAMES[s.strip()] for s in sources.split(",")]
        if "da verificare" in text:
            labels.append("da verificare")

        items.append({
            "iid": iid,
            "title": inline(title),
            "descHtml": f'<p class="item-desc">{inline(rest)}</p>' if rest else "",
            "type": section,
            "labels": labels,
            "isBug": iid in DEFECT_IDS,
            "created": "",
            "updated": "",
            "confidential": False,
            "url": "",
        })
    return items


def adapt_page(page):
    page = page.replace("Backlog &middot; GitLab work items", "Backlog &middot; punti aperti di iORM (fork iORM_MrSw)")
    page = page.replace('items.length + " work item"', 'items.length + " punti"')
    page = page.replace('"gitlab-backlog-checked:"', '"open-backlog-iorm-checked:"')
    # no creation/update dates for these items: show only the ID
    page = page.replace(
        "const dateStr = it.updated ? `#${it.iid} &middot; creato ${it.created} &middot; agg. ${it.updated}` : "
        "`#${it.iid} &middot; creato ${it.created}`;",
        "const dateStr = `${it.iid}`;")
    page = page.replace(
        "</style>",
        '  code { font-family: "JetBrains Mono", monospace; font-size: .9em; background: var(--paper);'
        ' padding: 0 3px; border-radius: 3px; }\n</style>', 1)
    return page


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("md_path", type=Path, nargs="?", default=DEFAULT_MD, help="Markdown backlog to convert")
    parser.add_argument("-o", "--output", type=Path, default=None, help="Output HTML path (default: <md name>.html)")
    parser.add_argument("--title", default="Backlog dei punti aperti - iORM (fork iORM_MrSw)", help="Report title")
    args = parser.parse_args()

    if not args.md_path.exists():
        sys.exit(f"File not found: {args.md_path}")

    items = read_items(args.md_path)
    if not items:
        sys.exit("No backlog rows found (expected tables with rows like '| A1 | text | M |').")

    template = load_gitlab_template()
    page = adapt_page(template.build_html(items, args.title, args.md_path.name))

    output_path = args.output or args.md_path.with_suffix(".html")
    output_path.write_text(page, encoding="utf-8")
    print(f"Wrote {output_path} ({len(items)} items, {len({i['type'] for i in items})} groups)")


if __name__ == "__main__":
    main()
