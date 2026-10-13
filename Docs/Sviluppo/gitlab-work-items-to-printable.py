#!/usr/bin/env python3
"""Convert a GitLab work items CSV export into a printable, self-contained HTML report.

Usage:
    python gitlab-work-items-to-printable.py <export.csv> [-o output.html] [--title "..."] [--include-closed]

Reads the standard GitLab "Export as CSV" work items format (Issues/Work Items list ->
Export as CSV): ID, IID, Title, Description, Type, URL, State, Confidential, Locked,
Milestone, Labels, Author, Author Username, Assignee, Assignee Username, Created At (UTC),
Updated At (UTC), Closed At (UTC), Due Date, Start Date, Parent ID, Parent IID, Parent Title,
Time Estimate, Time Spent, Weight.

By default only "Open" items are included (this is meant to produce a printable backlog/
to-do list); pass --include-closed to keep everything.

No third-party dependencies - stdlib only, so it runs with any Python 3.8+ install.

Design/layout note: this reproduces the same visual design used for the original manually
built "Backlog Exigit" printable artifact (see Docs/Sviluppo/Backlog-Work-Items-Analisi.md),
but descriptions are used verbatim from the CSV (no manual translation/paraphrasing like the
first hand-built version had) - it is a mechanical conversion, not an editorial one.
"""

import argparse
import csv
import html
import json
import re
import sys
from datetime import date
from pathlib import Path


IMAGE_MARKDOWN_RE = re.compile(r"!\[[^\]]*\]\([^)]*\)(?:\{[^}]*\})?")
BULLET_LINE_RE = re.compile(r"^\s*[-*]\s+(.*)$")


def esc(text):
    # quote=True (default): title/desc text also gets embedded inside HTML attributes
    # (e.g. the checkbox's aria-label), not just as element content - must be attribute-safe.
    return html.escape(text or "")


def description_to_html(raw_description):
    """Turn a GitLab Markdown-ish description into safe, minimal HTML (paragraphs + bullet
    lists only - no full Markdown parser, on purpose, to keep this dependency-free)."""
    if not raw_description:
        return "", False

    had_images = bool(IMAGE_MARKDOWN_RE.search(raw_description))
    text = IMAGE_MARKDOWN_RE.sub("", raw_description)

    lines = [line.rstrip() for line in text.splitlines()]
    blocks = []
    paragraph_lines = []
    bullet_items = []

    def flush_paragraph():
        if paragraph_lines:
            joined = " ".join(l.strip() for l in paragraph_lines if l.strip())
            if joined:
                blocks.append(("p", joined))
            paragraph_lines.clear()

    def flush_bullets():
        if bullet_items:
            blocks.append(("ul", list(bullet_items)))
            bullet_items.clear()

    for line in lines:
        bullet_match = BULLET_LINE_RE.match(line)
        if bullet_match:
            flush_paragraph()
            bullet_items.append(bullet_match.group(1).strip())
        elif not line.strip():
            flush_paragraph()
            flush_bullets()
        else:
            flush_bullets()
            paragraph_lines.append(line)

    flush_paragraph()
    flush_bullets()

    html_parts = []
    for kind, content in blocks:
        if kind == "p":
            html_parts.append(f"<p class=\"item-desc\">{esc(content)}</p>")
        else:
            items_html = "".join(f"<li>{esc(item)}</li>" for item in content)
            html_parts.append(f"<ul class=\"item-bullets\">{items_html}</ul>")

    if had_images:
        html_parts.append(
            "<p class=\"item-desc item-note\">(allegati/immagini presenti sul work item originale, non riportati qui)</p>"
        )

    return "".join(html_parts), had_images


def parse_labels(raw_labels):
    if not raw_labels:
        return []
    return [label.strip() for label in raw_labels.split(",") if label.strip()]


def read_items(csv_path, include_closed):
    items = []
    with open(csv_path, "r", encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        missing = {"IID", "Title", "Description", "Type", "State", "Labels",
                   "Created At (UTC)", "Updated At (UTC)", "Confidential"} - set(reader.fieldnames or [])
        if missing:
            sys.exit(f"Input CSV is missing expected column(s): {', '.join(sorted(missing))}")

        for row in reader:
            state = (row.get("State") or "").strip()
            if not include_closed and state and state.lower() != "open":
                continue

            desc_html, _ = description_to_html((row.get("Description") or "").strip())
            labels = parse_labels(row.get("Labels"))

            items.append({
                "iid": (row.get("IID") or "").strip(),
                "title": esc((row.get("Title") or "").strip()),
                "descHtml": desc_html,
                "type": (row.get("Type") or "Item").strip() or "Item",
                "labels": labels,
                "isBug": any(l.lower() == "bug" for l in labels),
                "created": (row.get("Created At (UTC)") or "").strip()[:10],
                "updated": (row.get("Updated At (UTC)") or "").strip()[:10],
                "confidential": (row.get("Confidential") or "").strip().lower() == "yes",
                "url": (row.get("URL") or "").strip(),
            })

    for it in items:
        if it["updated"] == it["created"]:
            it["updated"] = ""

    return items


TYPE_BADGE_PALETTE = [
    ("chip-1", "#efeade", "#211f1a"),
    ("chip-2", "#f4ead9", "#7a5a3a"),
    ("chip-3", "#dde7e4", "#2f5a51"),
    ("chip-4", "#e6e0f0", "#4a3b70"),
    ("chip-5", "#f0e0e6", "#6f3a52"),
]


def build_type_styles(type_names):
    styles = []
    for i, name in enumerate(type_names):
        slug, bg, fg = TYPE_BADGE_PALETTE[i % len(TYPE_BADGE_PALETTE)]
        styles.append(f'.badge.type-{i} {{ background: {bg}; color: {fg}; }}')
    return "\n  ".join(styles)


PAGE_TEMPLATE = """<title>{title}</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Source+Serif+4:opsz,wght@8..60,400;8..60,600;8..60,700&family=Public+Sans:wght@400;500;600;700&family=JetBrains+Mono:wght@400;500&display=swap" rel="stylesheet">
<style>
  :root {{
    --paper: #faf8f3;
    --paper-raised: #ffffff;
    --ink: #211f1a;
    --muted: #6b6357;
    --line: #ddd6c7;
    --accent: #3c6e63;
    --bug: #a8402a;
    --bug-bg: #f8e4dd;
  }}

  @media (prefers-color-scheme: dark) {{
    :root:not([data-theme="light"]) {{
      --paper: #171613; --paper-raised: #201e1a; --ink: #eeeae0; --muted: #a39c8c;
      --line: #38352c; --accent: #6fb3a4; --bug: #e08669; --bug-bg: #3a2019;
    }}
  }}
  :root[data-theme="dark"] {{
    --paper: #171613; --paper-raised: #201e1a; --ink: #eeeae0; --muted: #a39c8c;
    --line: #38352c; --accent: #6fb3a4; --bug: #e08669; --bug-bg: #3a2019;
  }}

  * {{ box-sizing: border-box; }}
  body {{
    background: var(--paper); color: var(--ink);
    font-family: "Public Sans", -apple-system, "Segoe UI", sans-serif;
    padding-inline: 16px; padding-block: 40px; font-size: 15px; line-height: 1.5;
  }}
  .page {{ max-width: 880px; margin-inline: auto; }}
  header.report-head {{ border-bottom: 3px solid var(--ink); padding-bottom: 20px; margin-bottom: 28px; }}
  .eyebrow {{ font-family: "JetBrains Mono", monospace; font-size: 12px; letter-spacing: .08em; text-transform: uppercase; color: var(--accent); margin: 0 0 8px; }}
  h1 {{ font-family: "Source Serif 4", Georgia, serif; font-weight: 700; font-size: clamp(28px, 5vw, 38px); margin: 0 0 10px; text-wrap: balance; }}
  .subtitle {{ color: var(--muted); font-size: 14px; margin: 0 0 18px; }}
  .stats {{ display: flex; flex-wrap: wrap; gap: 10px; }}
  .stat {{ background: var(--paper-raised); border: 1px solid var(--line); border-radius: 6px; padding: 8px 14px; display: flex; align-items: baseline; gap: 8px; }}
  .stat b {{ font-family: "Source Serif 4", serif; font-size: 20px; font-variant-numeric: tabular-nums; }}
  .stat span {{ font-size: 12px; color: var(--muted); text-transform: uppercase; letter-spacing: .04em; }}
  section.group {{ margin-bottom: 34px; }}
  h2.group-title {{ font-family: "Source Serif 4", serif; font-size: 20px; font-weight: 600; margin: 0 0 14px; padding-bottom: 8px; border-bottom: 1px solid var(--line); display: flex; align-items: baseline; gap: 10px; }}
  h2.group-title .count {{ font-family: "JetBrains Mono", monospace; font-size: 13px; color: var(--muted); font-weight: 400; }}
  /* Plain block flow, not flex: Chromium print pagination can clip/drop content inside a flex
     container that spans multiple printed pages (last items silently disappearing) - margin-based
     spacing on li.item below paginates reliably instead. */
  ol.items {{ list-style: none; margin: 0; padding: 0; }}
  li.item {{ background: var(--paper-raised); border: 1px solid var(--line); border-left: 4px solid var(--accent); border-radius: 4px; padding: 12px 16px; margin-bottom: 12px; break-inside: avoid; page-break-inside: avoid; display: flex; gap: 12px; align-items: flex-start; }}
  li.item.is-bug {{ border-left-color: var(--bug); }}
  li.item.is-checked {{ opacity: .55; }}
  li.item.is-checked .item-title {{ text-decoration: line-through; }}
  .item-check {{
    flex: none; width: 19px; height: 19px; margin-top: 2px;
    accent-color: var(--accent); cursor: pointer;
  }}
  .item-content {{ flex: 1; min-width: 0; }}
  .item-meta {{ display: flex; flex-wrap: wrap; align-items: center; gap: 8px; margin-bottom: 6px; font-family: "JetBrains Mono", monospace; font-size: 11.5px; color: var(--muted); }}
  .id-chip {{ color: var(--ink); font-weight: 500; }}
  .badge {{ font-family: "Public Sans", sans-serif; font-size: 11px; font-weight: 600; padding: 2px 8px; border-radius: 100px; letter-spacing: .02em; }}
  .badge.label-bug {{ background: var(--bug-bg); color: var(--bug); }}
  .label-tag {{ font-family: "Public Sans", sans-serif; font-size: 11px; color: var(--muted); }}
  .label-tag::before {{ content: "#"; opacity: .6; }}
  h3.item-title {{ font-family: "Source Serif 4", serif; font-size: 16.5px; font-weight: 600; margin: 0 0 4px; text-wrap: balance; }}
  p.item-desc {{ margin: 0 0 4px; color: var(--ink); font-size: 13.5px; }}
  p.item-desc.item-note {{ color: var(--muted); font-style: italic; }}
  ul.item-bullets {{ margin: 6px 0 0; padding-left: 18px; font-size: 13px; color: var(--muted); }}
  ul.item-bullets li {{ margin-bottom: 2px; }}
  footer.report-foot {{ margin-top: 40px; padding-top: 16px; border-top: 1px solid var(--line); font-size: 12px; color: var(--muted); display: flex; justify-content: space-between; gap: 12px; flex-wrap: wrap; }}
  {type_styles}
  @media print {{
    body {{ padding: 0; font-size: 12.5px; background: #fff; color: #000; }}
    :root, :root[data-theme] {{ --paper:#fff; --paper-raised:#fff; --ink:#000; --muted:#444; --line:#bbb; --accent:#000; --bug:#000; --bug-bg:#eee; }}
    .page {{ max-width: none; }}
    li.item {{ border-color: #999 !important; break-inside: avoid; }}
    .item-check {{ accent-color: #000; -webkit-print-color-adjust: exact; print-color-adjust: exact; }}
    a {{ color: inherit; text-decoration: none; }}
  }}
</style>

<div class="page">
  <header class="report-head">
    <p class="eyebrow">Backlog &middot; GitLab work items</p>
    <h1>{title}</h1>
    <p class="subtitle">Generato il {generated_date} da {source_file} &mdash; <span id="rangeLabel"></span></p>
    <div class="stats" id="stats"></div>
  </header>

  <div id="groups"></div>

  <footer class="report-foot">
    <span>Fonte: {source_file}</span>
    <span id="totalLabel"></span>
  </footer>
</div>

<script>
  const items = {items_json};
  const typeOrder = {type_order_json};

  const groupsEl = document.getElementById("groups");
  const statsEl = document.getElementById("stats");
  const totalEl = document.getElementById("totalLabel");
  const rangeEl = document.getElementById("rangeLabel");

  const bugs = items.filter(i => i.isBug);
  const dates = items.map(i => i.created).filter(Boolean).sort();

  rangeEl.textContent = items.length + " work item" + (dates.length ? " (" + dates[0] + " to " + dates[dates.length - 1] + ")" : "");
  totalEl.textContent = items.length + " voci totali";

  const stats = [{{n: items.length, label: "Totale"}}];
  typeOrder.forEach(t => stats.push({{n: items.filter(i => i.type === t).length, label: t}}));
  stats.push({{n: bugs.length, label: "Bug"}});
  statsEl.innerHTML = stats.map(s => `<div class="stat"><b>${{s.n}}</b><span>${{s.label}}</span></div>`).join("");

  const CHECK_STORAGE_KEY = "gitlab-backlog-checked:" + {source_key_json};

  function loadChecked() {{
    try {{
      return new Set(JSON.parse(localStorage.getItem(CHECK_STORAGE_KEY) || "[]"));
    }} catch (e) {{
      return new Set();
    }}
  }}

  function saveChecked(set) {{
    try {{
      localStorage.setItem(CHECK_STORAGE_KEY, JSON.stringify([...set]));
    }} catch (e) {{ /* ignore - private window, blocked storage, etc. */ }}
  }}

  const checkedIds = loadChecked();

  window.toggleItem = function (iid, checked) {{
    if (checked) checkedIds.add(iid); else checkedIds.delete(iid);
    saveChecked(checkedIds);
    const li = document.getElementById("item-" + iid);
    if (li) li.classList.toggle("is-checked", checked);
  }};

  function renderItem(it) {{
    const typeIndex = typeOrder.indexOf(it.type);
    const typeBadge = `<span class="badge type-${{typeIndex}}">${{it.type}}</span>`;
    const bugBadge = it.isBug ? `<span class="badge label-bug">bug</span>` : "";
    const otherLabels = it.labels.filter(l => l.toLowerCase() !== "bug")
      .map(l => `<span class="label-tag">${{l}}</span>`).join("");
    const dateStr = it.updated ? `#${{it.iid}} &middot; creato ${{it.created}} &middot; agg. ${{it.updated}}` : `#${{it.iid}} &middot; creato ${{it.created}}`;
    const conf = it.confidential ? ` &middot; 🔒` : "";
    const isChecked = checkedIds.has(it.iid);
    return `<li class="item${{it.isBug ? " is-bug" : ""}}${{isChecked ? " is-checked" : ""}}" id="item-${{it.iid}}">
      <input type="checkbox" class="item-check" aria-label="Segna come fatto: ${{it.title}}"${{isChecked ? " checked" : ""}} onchange="toggleItem('${{it.iid}}', this.checked)">
      <div class="item-content">
        <div class="item-meta">
          <span class="id-chip">${{dateStr}}${{conf}}</span>
          ${{typeBadge}}${{bugBadge}}${{otherLabels}}
        </div>
        <h3 class="item-title">${{it.title}}</h3>
        ${{it.descHtml}}
      </div>
    </li>`;
  }}

  function renderGroup(name) {{
    const list = items.filter(i => i.type === name);
    if (!list.length) return "";
    return `<section class="group">
      <h2 class="group-title">${{name}} <span class="count">${{list.length}}</span></h2>
      <ol class="items">${{list.map(renderItem).join("")}}</ol>
    </section>`;
  }}

  groupsEl.innerHTML = typeOrder.map(renderGroup).join("");
</script>
"""


def build_html(items, title, source_file):
    type_order = []
    for it in items:
        if it["type"] not in type_order:
            type_order.append(it["type"])

    return PAGE_TEMPLATE.format(
        title=esc(title),
        generated_date=date.today().isoformat(),
        source_file=esc(source_file),
        items_json=json.dumps(items, ensure_ascii=False),
        type_order_json=json.dumps(type_order, ensure_ascii=False),
        source_key_json=json.dumps(source_file, ensure_ascii=False),
        type_styles=build_type_styles(type_order),
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("csv_path", type=Path, help="Path to the GitLab work items CSV export")
    parser.add_argument("-o", "--output", type=Path, default=None, help="Output HTML path (default: <csv name>.html)")
    parser.add_argument("--title", default="Backlog", help="Report title (default: Backlog)")
    parser.add_argument("--include-closed", action="store_true", help="Include Closed items too (default: Open only)")
    args = parser.parse_args()

    if not args.csv_path.exists():
        sys.exit(f"File not found: {args.csv_path}")

    items = read_items(args.csv_path, args.include_closed)
    if not items:
        sys.exit("No matching work items found in the CSV (check --include-closed if you expected closed items too).")

    output_path = args.output or args.csv_path.with_suffix(".html")
    html_content = build_html(items, args.title, args.csv_path.name)
    output_path.write_text(html_content, encoding="utf-8")

    print(f"Wrote {output_path} ({len(items)} items)")


if __name__ == "__main__":
    main()
