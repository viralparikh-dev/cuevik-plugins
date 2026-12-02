#!/usr/bin/env python3
"""Build the Cuevik Plugins guides from their .md sources, after sync checks.

Usage:  python docs/guides/build_docs.py            build everything; stops if a check fails
        python docs/guides/build_docs.py --write    refresh the generated blocks in the Walkthrough .md first
        python docs/guides/build_docs.py --check    run the checks only, write nothing
        python docs/guides/build_docs.py --release  also require exact plugin versions (final merge)
        python docs/guides/build_docs.py --verify-built   rebuild into a temp folder and compare with the
                                                    committed HTML and PDFs; write nothing (CI, Linux)

Edited by hand: Cuevik-Plugins_Walkthrough.md, Cuevik-Plugins_Overview.md and the diagrams in img/
(static SVG: the .md links each as an image so GitHub shows it; the build inlines it). Generated:
  Walkthrough .html + .pdf, Overview .html + .pdf.

Blocks between <!-- gen:NAME --> markers in the Walkthrough .md are generated from the step
registry (steps.yml), the default lineage and the two command tables in the Walkthrough itself, so
they cannot drift from them. The checks stop the build when:
  1. a generated block is stale
  2. the guide's plugin versions differ from plugin.json (major.minor; exact with --release)
  3. a command is documented but not a real step, or a step / skill on disk is undocumented
  4. an internal #link does not resolve, or a guide points at a temporary design doc
  5. a term from the local, gitignored .private-terms appears in a guide
  6. the Overview exposes an internal term, or lists different commands than the Walkthrough
  7. a command's Available / Planned tag disagrees with whether its skill exists on disk
  8. a guide links a diagram in img/ that does not exist (checks 5 and 6 also scan its text)
--verify-built adds one more: the committed HTML must equal a fresh build byte for byte, and each
committed PDF must have the same text as a fresh one with whitespace ignored (so a line that breaks
differently under another font does not count). Build on Linux, like the committed PDFs.
"""
import argparse, base64, html as H, json, re, sys
from pathlib import Path
import markdown, yaml

DOCS = Path(__file__).resolve().parent
ROOT = DOCS.parent.parent
WALK = DOCS / "Cuevik-Plugins_Walkthrough.md"
OVER = DOCS / "Cuevik-Plugins_Overview.md"
PLUGINS = ("cuevik-start", "cuevik-ship", "cuevik-docs", "cuevik-deck")
T1 = "What each command does"
T2 = "Branches and files (ship, docs and utility commands)"
CMD = re.compile(r"`/(cuevik-[a-z]+):([\w-]+)`")
GEN = re.compile(r"<!-- gen:([\w-]+) -->(.*?)<!-- /gen:\1 -->", re.S)
# Terms the Overview must not show: it is for a dev team, which knows PRs but should not need the
# plugins' internals.
OVERVIEW_BANNED = re.compile(
    r"(?i:\.cuevik|\.claude|lineage|runner|steps\.yml|SKILL\.md|worktree|frontmatter|contracts?"
    r"|DECISIONS\.md|\bbranch(?:es)?\b|\bgh\b|\bphase\b)")
FIGURE = re.compile(r"!\[[^\]]*\]\((img/[\w.-]+\.svg)\)")


def figure_text(text):
    """The visible text of every diagram a guide links, so the term checks cover it too."""
    out = []
    for rel in FIGURE.findall(text):
        path = DOCS / rel
        if not path.is_file():
            fail(f"a guide links {rel}, which does not exist")
        svg = re.sub(r"<style>.*?</style>", "", path.read_text(encoding="utf-8"), flags=re.S)
        out.append(H.unescape(re.sub(r"<[^>]+>", " ", svg)))
    return "\n".join(out)


def fail(msg):
    sys.exit(f"CHECK FAILED: {msg}")


def warn(msg):
    print(f"warning: {msg}")


def slug(value, sep="-"):
    value = re.sub(r"[^\w\s-]", "", value).strip().lower()
    return re.sub(r"[-\s]+", sep, value)


def names(cmds):
    return ", ".join(f"/{p}:{c}" for p, c in sorted(cmds))


def status_of(plugin, command, skills):
    return "Available" if (plugin, command) in skills else "Planned"


# ---------------------------------------------------------------------------------------------
# Data: what the plugins themselves say (step registry, default lineage, versions, skills)
# ---------------------------------------------------------------------------------------------
def load():
    def read(*parts):
        return ROOT.joinpath(*parts).read_text(encoding="utf-8")

    versions = {p: json.loads(read("plugins", p, ".claude-plugin", "plugin.json"))["version"] for p in PLUGINS}
    steps = yaml.safe_load(read("plugins", "cuevik-start", "references", "steps.yml"))["steps"]
    lineage = {d["path"]: d for d in json.loads(read("contracts", "lineage", "lineage.example.json"))["documents"]}
    for s in steps:
        doc = lineage.get(s["outputs"][0])
        if doc is None:
            fail(f"step {s['id']}: no lineage entry for its primary output {s['outputs'][0]}")
        s.update(owner=doc["owner"], reviewers=doc["reviewers"], reads=doc["upstream"])
    skills = {(p, f.parent.name) for p in PLUGINS for f in (ROOT / "plugins" / p / "skills").glob("*/SKILL.md")}
    return {"versions": versions, "steps": steps, "docs": list(lineage.values()), "skills": skills}


def table_rows(text, heading):
    """(header, body rows) of the first table under the H2/H3 `heading`."""
    m = re.search(rf"^#{{2,3}} {re.escape(heading)}[ \t]*$", text, re.M)
    if not m:
        fail(f"{WALK.name}: no section '{heading}'")
    rest = text[m.end():]
    end = re.search(r"^#{1,6} ", rest, re.M)
    lines = [l.strip() for l in (rest[: end.start()] if end else rest).splitlines() if l.lstrip().startswith("|")]
    rows = [[c.strip() for c in l.strip("|").split("|")] for l in lines]
    return rows[0], rows[2:]


def command_table(text, heading, ncols, status=False):
    """{(plugin, command): [other cells]} from a table whose first column is a `/plugin:command`.
    With status=True the last column is the Available / Planned tag, which is checked and not returned."""
    out = {}
    header, rows = table_rows(text, heading)
    if status and header[-1] != "Status":
        fail(f"'{heading}': the last column must be Status")
    for row in rows:
        if status:
            if row[-1] not in ("Available", "Planned"):
                fail(f"'{heading}': {row[0]} needs Available or Planned in the Status column")
            row = row[:-1]
        m = CMD.fullmatch(row[0])
        if not m or len(row) != ncols:
            fail(f"'{heading}': bad row {row[0]!r} (want a `/plugin:command` and {ncols} columns)")
        if m.groups() in out:
            fail(f"'{heading}': {row[0]} is listed twice")
        out[m.groups()] = row[1:]
    return out


# ---------------------------------------------------------------------------------------------
# Generated content: facts lines and tables, from the step registry and the default lineage
# ---------------------------------------------------------------------------------------------
def step_facts(d):
    """One facts line per cuevik-start step, keyed by gen block name. A bootstrap step reads nothing."""
    out, steps = {}, d["steps"]
    for i, s in enumerate(steps):
        reads = [] if s.get("bootstrap") else s["reads"]
        nxt = steps[i + 1]["id"] if i + 1 < len(steps) else "cleanup"
        read_list = ", ".join(f"`{u}`" for u in reads) or "—"
        write_list = ", ".join(f"`{o}`" for o in s["outputs"])
        out[f"step-{s['id']}"] = (f"**Status:** {status_of('cuevik-start', s['id'], d['skills'])}  ·  **Owner:** {s['owner']}  ·  "
                                  f"**Reviewers:** {', '.join(s['reviewers'])}  ·  "
                                  f"**Reads:** {read_list}  ·  **Writes:** {write_list}  ·  **Then:** `/cuevik-start:{nxt}`")
    return out


def doc_owners(d):
    rows = ["| Document | Owner | Reviewers | Built from |", "|---|---|---|---|"]
    for x in d["docs"]:
        rows.append("| `{}` | {} | {} | {} |".format(
            x["path"], x["owner"], ", ".join(x["reviewers"]), ", ".join(f"`{u}`" for u in x["upstream"]) or "—"))
    return "\n".join(rows)


def command_facts(d, t2):
    """One facts line per command outside the nine steps, from the branches-and-files table."""
    none = lambda cell: "none" if cell == "—" else cell
    return {f"cmd-{p}-{c}": (f"**Status:** {status_of(p, c, d['skills'])}  ·  **Branch:** {none(branch)}  ·  "
                             f"**PR to:** {none(pr_to)}  ·  **Writes:** {writes}  ·  **You:** {you}")
            for (p, c), (branch, pr_to, writes, you) in t2.items()}


def downstream(d):
    """For each document: what a change to it flags for review (every document built from it, frozen ones skipped)."""
    docs = d["docs"]

    def built_from(path):
        seen, todo = set(), [path]
        while todo:
            cur = todo.pop()
            for x in docs:
                if cur in x["upstream"] and x["path"] not in seen:
                    seen.add(x["path"])
                    todo.append(x["path"])
        return seen

    rows = ["| When you change | It flags for review |", "|---|---|"]
    for x in docs:
        hit = built_from(x["path"])
        flagged = [y["path"] for y in docs if y["path"] in hit and not y.get("frozen")]
        rows.append(f"| `{x['path']}` | {', '.join(f'`{p}`' for p in flagged) or 'nothing'} |")
    return "\n".join(rows)


def render_blocks(d, t1, t2):
    blocks = step_facts(d)
    blocks.update(command_facts(d, t2))
    blocks["downstream"] = downstream(d)
    blocks["doc-owners"] = doc_owners(d)
    return blocks


STATUS_ROW = re.compile(r"^(\|\s*`/(cuevik-[a-z]+):([\w-]+)`\s*\|.*\|)\s*(?:Available|Planned)\s*\|[ \t]*$", re.M)


def set_status(text, skills):
    """Rewrite each command row's trailing Available / Planned cell from the skills on disk."""
    return STATUS_ROW.sub(lambda m: f"{m[1]} {status_of(m[2], m[3], skills)} |", text)


def sync(walk, over, d, t1, t2, write):
    blocks = render_blocks(d, t1, t2)
    found = {m[1] for m in GEN.finditer(walk)}
    for name in sorted(set(blocks) ^ found):
        fail(f"{WALK.name}: " + (f"no <!-- gen:{name} --> block" if name in blocks else f"unknown generated block '{name}'"))
    stale = [m[1] for m in GEN.finditer(walk) if m[2].strip() != blocks[m[1]]]
    new_walk, new_over = set_status(walk, d["skills"]), set_status(over, d["skills"])
    if new_walk != walk:
        stale.append("Walkthrough status tags")
    if new_over != over:
        stale.append("Overview status tags")
    if not stale:
        return walk, over
    if not write:
        fail(f"generated content is stale ({', '.join(stale)}). Run: python docs/guides/build_docs.py --write")
    new_walk = GEN.sub(lambda m: f"<!-- gen:{m[1]} -->\n\n{blocks[m[1]]}\n\n<!-- /gen:{m[1]} -->", new_walk)
    WALK.write_text(new_walk, encoding="utf-8")
    OVER.write_text(new_over, encoding="utf-8")
    print(f"refreshed {', '.join(stale)}")
    return new_walk, new_over


# ---------------------------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------------------------
def checks(walk, over, d, t1, t2, release):
    head = "\n".join(walk.splitlines()[:8])
    for p in PLUGINS:
        m = re.search(rf"{p} (\d+\.\d+(?:\.\d+)?)", head)
        if not m:
            fail(f"{WALK.name}: header does not state a version for {p}")
        given, want = m[1], d["versions"][p]
        if given.split(".")[:2] != want.split(".")[:2]:
            fail(f"{p}: guide covers {given} but plugin.json is {want}")
        if release and given != want:
            fail(f"{p}: --release needs the exact version; guide says {given}, plugin.json is {want}")
        if given.count(".") == 2 and given != want:
            warn(f"{p}: guide says {given}, plugin.json is {want}")

    if bad := [s["id"] for s in d["steps"] if s["branch"] != f"init/{s['slug']}"]:
        fail(f"steps.yml branch is no longer init/<slug> for {bad}; update section 5 of the Walkthrough")
    documented = set(t1)
    steps = {("cuevik-start", s["id"]) for s in d["steps"]}
    if gap := steps - documented:
        fail(f"steps in steps.yml missing from '{T1}': {names(gap)}")
    numbered = {c for c in documented if c[0] == "cuevik-start" and re.match(r"\d\d-", c[1])}
    if extra := numbered - steps:
        fail(f"numbered cuevik-start commands that are not steps in steps.yml: {names(extra)}")
    if diff := (documented - steps) ^ set(t2):
        fail(f"'{T2}' must list exactly the commands outside the nine steps; difference: {names(diff)}")
    if undocumented := d["skills"] - documented:
        fail(f"skills exist on disk but are not documented: {names(undocumented)}")

    ids = {slug(re.sub(r"[`*]", "", m[1])) for m in re.finditer(r"^#{2,3} (.+)$", walk, re.M)}
    if broken := [l for l in re.findall(r"\]\(#([^)]+)\)", walk) if l not in ids]:
        fail(f"broken internal links: {broken}")
    for name, text in ((WALK.name, walk), (OVER.name, over)):
        if m := re.search(r"DECISIONS|BUILD-PLAN|DRYRUN", text):
            fail(f"{name} mentions {m[0]}, a temporary design doc that is deleted at the last phase")

    walk_all, over_all = walk + "\n" + figure_text(walk), over + "\n" + figure_text(over)
    terms = ROOT / ".private-terms"
    if terms.exists():
        for t in (l.strip().lower() for l in terms.read_text(encoding="utf-8").splitlines() if l.strip() and not l.startswith("#")):
            for name, text in ((WALK.name, walk_all), (OVER.name, over_all)):
                if t in text.lower():
                    fail(f"{name} contains a private term from .private-terms: {t!r}")
    else:
        warn("privacy scan skipped: no .private-terms file (one term per line, gitignored)")

    if m := OVERVIEW_BANNED.search(over_all):
        fail(f"{OVER.name} exposes an internal term: {m[0]!r}")
    listed = set(re.findall(r"^\|\s*`/(cuevik-[a-z]+):([\w-]+)`", over, re.M))
    if listed != documented:
        fail(f"{OVER.name} must list the same commands as the Walkthrough; difference: {names(listed ^ documented)}")
    if len(re.findall(r"^\|\s*`/cuevik-", over, re.M)) != len(STATUS_ROW.findall(over)):
        fail(f"{OVER.name}: every command row needs Available or Planned in its last column")


# ---------------------------------------------------------------------------------------------
# Styling: Cuevik design tokens (light mode). Values are copied verbatim; change them only when
# the design system changes, and keep tier-1 primitives out of component rules (semantic tokens
# only).
# ---------------------------------------------------------------------------------------------
TOKENS = """
:root{
  /* tier 1 - brand primitives (verbatim) */
  --clay-100:#e7ebf0; --clay-300:#a0b0bf; --clay-600:#0c385a; --clay-700:#072740;
  --moss-100:#dfecf8; --moss-700:#1c689c;
  --stone-50:#fafafa; --stone-100:#f2f2f2; --stone-200:#d4d4d4; --stone-600:#676767; --stone-900:#1a1a1a;
  /* tier 2 - semantic tokens (the only names used below) */
  --background:var(--stone-50); --foreground:var(--stone-900);
  --card:#ffffff; --card-foreground:var(--stone-900);
  --primary:var(--clay-600); --primary-foreground:#ffffff; --primary-text:var(--clay-600);
  --primary-hover:var(--clay-700); --primary-muted:var(--clay-100); --primary-border:var(--clay-300);
  --muted:var(--stone-100); --muted-foreground:var(--stone-600);
  --border:var(--stone-200); --ring:var(--clay-600);
  --info:var(--moss-700); --info-muted:var(--moss-100); --info-border:#85a9c8;
  --warning:#9c5400; --warning-muted:#fbebd6; --warning-border:#d5b196;
  --destructive:#9b2d00; --destructive-muted:#f7eae6; --destructive-border:#d8a291;
  /* scales */
  --radius-sm:6px; --radius-md:10px; --radius-lg:16px;
  --text-xs:12px; --text-sm:13px; --text-base:15px; --text-md:17px; --text-lg:20px; --text-2xl:30px;
  --leading-tight:1.15; --leading-snug:1.35; --leading-normal:1.55;
  --tracking-tight:-0.01em;
  --shadow-xs:0 1px 2px rgba(26,26,26,0.06);
  --font-sans:"Archivo",Arial,Helvetica,sans-serif;
  --font-mono:"IBM Plex Mono",Consolas,Menlo,monospace;
}
"""

CSS = """
*{box-sizing:border-box;-webkit-print-color-adjust:exact;print-color-adjust:exact}
html,body{margin:0;background:var(--background);color:var(--foreground)}
body{font:400 var(--text-base)/var(--leading-normal) var(--font-sans)}
main{max-width:210mm;margin:0 auto;padding:13mm 14mm 16mm}
h1,h2,h3{font-weight:600;letter-spacing:var(--tracking-tight);color:var(--foreground)}
h1{font-size:var(--text-2xl);line-height:var(--leading-tight);margin:2px 0 8px}
h2{font-size:var(--text-lg);line-height:var(--leading-snug);margin:30px 0 10px;break-after:avoid;break-inside:avoid}
.keep{break-inside:avoid}
.keep>h2,.keep>h3{margin-top:0}
.keep.k2{margin-top:30px}
.keep.k3{margin-top:18px}
.keep:has(>.pg){break-before:page;margin-top:0}
.keep:has(+ .tbl),p:has(+ .tbl),.keep:has(>.facts){break-after:avoid}
section.sec{margin-top:30px}
h3{font-size:var(--text-md);line-height:var(--leading-snug);margin:18px 0 6px;break-after:avoid}
h2 .num{vertical-align:2px;margin-right:10px;display:inline-flex;align-items:center;justify-content:center;min-width:28px;height:28px;padding:0 8px;border-radius:999px;
  background:var(--foreground);color:var(--card);font-size:var(--text-sm);font-weight:600;letter-spacing:0}
p{margin:0 0 8px}
ul,ol{margin:4px 0 10px;padding-left:22px} li{margin:3px 0}
strong{font-weight:600}
a{color:var(--primary-text);font-weight:600;text-decoration:none}
a:hover{text-decoration:underline;color:var(--primary-hover)}
a:focus-visible{outline:3px solid var(--ring);outline-offset:2px;border-radius:var(--radius-sm)}
code{font-family:var(--font-mono);font-size:0.86em;background:var(--muted);border-radius:var(--radius-sm);padding:1px 5px;color:var(--foreground)}
pre{background:var(--card);border:1px solid var(--border);border-left:3px solid var(--primary);border-radius:var(--radius-md);
  padding:10px 14px;margin:8px 0 12px;overflow-x:auto;break-inside:avoid}
pre code{background:none;padding:0;font-size:var(--text-sm);line-height:1.6}
hr{display:none}

/* header */
.hero{margin-bottom:18px}
.eyebrow{font-size:var(--text-xs);font-weight:600;color:var(--muted-foreground);letter-spacing:0.04em}
.meta{display:flex;flex-wrap:wrap;gap:6px;margin:8px 0 12px}
.chip{display:inline-flex;align-items:center;gap:6px;border:1px solid var(--primary-border);background:var(--primary-muted);color:var(--primary-text);
  border-radius:999px;padding:2px 10px;font-size:var(--text-xs);font-weight:600}
.chip.neutral{border-color:var(--border);background:var(--card);color:var(--foreground)}
.chip .lbl{font-weight:700}
.chip code{background:none;padding:0;color:inherit;font-size:var(--text-xs)}
.lead{font-size:var(--text-md);line-height:var(--leading-snug);max-width:165mm}

/* contents card */
.toc{background:var(--card);border:1px solid var(--border);border-radius:var(--radius-lg);box-shadow:var(--shadow-xs);padding:12px 16px;margin:6px 0 4px;break-inside:avoid}
.toc .ttl{font-size:var(--text-sm);font-weight:600;color:var(--muted-foreground);margin-bottom:4px}
.toc ul{list-style:none;margin:0;padding:0;columns:2;column-gap:28px}
.toc li{margin:2px 0;font-size:var(--text-sm);break-inside:avoid}
.toc li ul{display:none}

/* tables */
.tbl.short{break-inside:avoid}
.tbl{border:1px solid var(--border);border-radius:var(--radius-md);overflow:hidden;background:var(--card);margin:8px 0 14px}
table{width:100%;border-collapse:collapse;font-size:var(--text-sm)}
th,td{text-align:left;vertical-align:top;padding:6px 10px;border-bottom:1px solid var(--border)}
thead{display:table-header-group}
th{background:var(--muted);color:var(--foreground);font-weight:600;font-size:var(--text-xs)}
tr:last-child td{border-bottom:0}
tr{break-inside:avoid}
td:first-child,td.nw{white-space:nowrap}
td code{white-space:nowrap}
td code.wrap{white-space:normal;overflow-wrap:anywhere}
.tbl.wide th,.tbl.wide td{padding-left:5px;padding-right:5px}  /* dense 5-column command tables: tighter sides to fit the portrait page box (vertical padding left to each page) */
tr.grp td{background:var(--primary-muted);color:var(--primary-text);font-weight:600}

.tag{display:inline-block;border-radius:999px;padding:1px 8px;font-size:var(--text-xs);font-weight:600;border:1px solid var(--border);white-space:nowrap}
.tag.available{background:var(--info-muted);border-color:var(--info-border);color:var(--info)}
.tag.planned{background:var(--card);border-style:dashed;border-color:var(--muted-foreground);color:var(--muted-foreground)}
.facts{background:var(--card);border:1px solid var(--border);border-radius:var(--radius-md);padding:8px 12px;font-size:var(--text-sm);line-height:var(--leading-snug)}

/* overview cards */
.cards{display:grid;grid-template-columns:repeat(3,1fr);gap:12px;margin:8px 0 6px}
.cards.two{grid-template-columns:repeat(2,1fr)}
.card-box{background:var(--card);border:1px solid var(--border);border-radius:var(--radius-lg);box-shadow:var(--shadow-xs);padding:12px 14px}
.card-box .keep{margin-top:0}
.card-box h3{margin:0 0 4px}
.card-box p{margin:0;font-size:var(--text-sm)}
h2.pb{break-before:page;margin-top:0}

/* diagrams from img/ */
figure.fig{margin:10px 0 12px;break-inside:avoid}
.fig svg{display:block;width:100%;height:auto}

/* footer note */
.foot{margin-top:22px;padding-top:8px;border-top:1px solid var(--border);font-size:var(--text-xs);color:var(--muted-foreground)}

@page{size:A4;margin:12mm 0 14mm}
@media print{:root{--background:#ffffff}main{padding-top:0;padding-bottom:0}pre,pre code{white-space:pre-wrap;overflow-wrap:anywhere}}
@media screen{main{background:var(--background)}}
@media screen and (max-width:820px){main{padding:16px}.toc ul{columns:1}td:first-child,td code{white-space:normal}.tbl{overflow-x:auto}.cards,.cards.two{grid-template-columns:1fr}}
"""

# Overview: every command on one page, so rows stay one line and the command column is fixed
OVERVIEW_CSS = "table{table-layout:fixed} th:first-child,td:first-child{width:285px} th:last-child,td:last-child{width:88px} table{font-size:12.5px} th,td{padding:3px 10px} .tbl{margin:4px 0 8px} h3{margin:12px 0 4px}"


def font_faces():
    faces = []
    for fam, stem, weights in (("Archivo", "archivo", (400, 600, 700)), ("IBM Plex Mono", "ibm-plex-mono", (400, 600))):
        for w in weights:
            b64 = base64.b64encode((DOCS / "fonts" / f"{stem}-latin-{w}-normal.woff2").read_bytes()).decode()
            faces.append(f'@font-face{{font-family:"{fam}";font-style:normal;font-weight:{w};font-display:block;'
                         f'src:url(data:font/woff2;base64,{b64}) format("woff2")}}')
    return "\n".join(faces)


def page_html(title, body, extra_css="", generator=None):
    gen = f'<meta name="generator" content="{generator}">' if generator else ""
    return (f'<!doctype html><html lang="en"><head><meta charset="utf-8">'
            f'<meta name="viewport" content="width=device-width,initial-scale=1">{gen}'
            f"<title>{H.escape(title)}</title><style>{font_faces()}\n{TOKENS}{CSS}{extra_css}</style></head>"
            f"<body><main>{body}</main></body></html>")


# ---------------------------------------------------------------------------------------------
# HTML documents
# ---------------------------------------------------------------------------------------------
def tag_el(soup, status):
    el = soup.new_tag("span", attrs={"class": f"tag {status.lower()}"})
    el.string = status
    return el


def shape(body_html, eyebrow, foot, overview=False):
    """Turn plain markdown HTML into the Cuevik document layout."""
    from bs4 import BeautifulSoup
    soup = BeautifulSoup(body_html, "html.parser")
    h1 = soup.find("h1")
    meta_p = h1.find_next_sibling("p")
    lead_p = meta_p.find_next_sibling("p")
    hero = soup.new_tag("header", attrs={"class": "hero"})
    eyebrow_el = soup.new_tag("div", attrs={"class": "eyebrow"}); eyebrow_el.string = eyebrow
    meta = soup.new_tag("div", attrs={"class": "meta"})
    for part in re.split(r"\s+·\s+", meta_p.decode_contents()):
        m = re.match(r"\s*<strong>([^<:]*):?</strong>\s*(.*)", part, re.S)
        if not m:
            fail(f"header line must be '**Label:** value  ·  **Label:** value', got: {part!r}")
        chip = soup.new_tag("span", attrs={"class": "chip" if m[1] == "Plugins" else "chip neutral"})
        lbl = soup.new_tag("span", attrs={"class": "lbl"}); lbl.string = m[1]
        val = soup.new_tag("span"); val.append(BeautifulSoup(m[2], "html.parser"))
        chip.append(lbl); chip.append(val)
        meta.append(chip)
    lead_p["class"] = "lead"
    h1.insert_before(hero)
    for el in (eyebrow_el, h1.extract(), meta):
        hero.append(el)
    meta_p.decompose()
    hero.append(lead_p.extract())
    for h2 in soup.find_all("h2"):
        m = re.match(r"(\d+)\.\s+(.*)", h2.get_text())
        if m:
            h2.clear()
            num = soup.new_tag("span", attrs={"class": "num"}); num.string = m[1]
            h2.append(num); h2.append(m[2])
    if overview:
        h2s = soup.find_all("h2")
        for title in ("What you get", "How it helps your team", "The three setups"):  # each H3 + its paragraph becomes a card
            head = next(h for h in h2s if h.get_text().startswith(title))
            sibs = []
            for s in head.find_next_siblings():
                if s.name == "h2":
                    break
                sibs.append(s)
            grid = soup.new_tag("div", attrs={"class": "cards two" if sum(s.name == "h3" for s in sibs) in (2, 4) else "cards"})
            head.insert_after(grid)
            box = None
            for s in sibs:
                if s.name == "h3":
                    box = soup.new_tag("div", attrs={"class": "card-box"}); grid.append(box)
                box.append(s.extract())
        next(h for h in h2s if h.get_text().startswith("Every command"))["class"] = "pb"
    for t in soup.find_all("table"):
        short = len(t.find_all("tr")) <= 9
        wide = len(t.find_all("th")) >= 5  # a dense command table: tighter padding (CSS .tbl.wide) keeps it in the page box
        wrap = soup.new_tag("div", attrs={"class": " ".join(["tbl"] + (["short"] if short else []) + (["wide"] if wide else []))}); t.wrap(wrap)
        for td in t.find_all("td"):
            txt = td.get_text(strip=True)
            if txt in ("Available", "Planned"):  # the status tag
                td.clear(); td.append(tag_el(soup, txt)); td["class"] = "nw"
            elif len(txt) <= 12:
                td["class"] = "nw"
        for code in t.find_all("code") if wide else []:
            if len(code.get_text()) > 24:  # only a wide table needs its long paths to wrap, at a slash
                marked = code.decode_contents().replace("/", "/<wbr>")
                code.clear(); code.append(BeautifulSoup(marked, "html.parser")); code["class"] = "wrap"
    for p in soup.find_all("p"):
        if p.get_text().startswith("Status:") and p.find("strong"):  # the generated facts line under a command heading
            p["class"] = "facts"
            tagged = re.sub(r"(<strong>Status:</strong>)\s*(Available|Planned)",
                            lambda m: f'{m[1]} <span class="tag {m[2].lower()}">{m[2]}</span>', p.decode_contents())
            p.clear(); p.append(BeautifulSoup(tagged, "html.parser"))
    # keep every heading with the block that follows it (no orphaned headings at page foot)
    for h in soup.find_all(["h2", "h3"]):
        nxt = h.find_next_sibling()
        if nxt is None:
            continue
        if "tbl" in (nxt.get("class") or []) and len(nxt.find_all("tr")) > 9:
            continue  # long tables may split across pages (header row repeats); short ones stay with their heading
        if nxt.name in ("ul", "ol") and len(nxt.find_all("li")) > 4:
            continue  # a long list may split; the heading's own break-after:avoid keeps it with the first item
        keep = soup.new_tag("div", attrs={"class": f"keep k{h.name[1]}"})
        h.insert_before(keep); keep.append(h.extract()); keep.append(nxt.extract())
    if foot:
        el = soup.new_tag("div", attrs={"class": "foot"}); el.string = foot
        soup.append(el)
    return str(soup)


def convert(text):
    md = markdown.Markdown(extensions=["tables", "fenced_code", "toc", "sane_lists"],
                           extension_configs={"toc": {"slugify": slug, "toc_depth": "2-3"}})
    return inline_figures(md.convert(text)), md


def inline_figures(body):
    """Swap each <img> of a diagram in img/ for the SVG itself: the HTML stays one file, and the PDF
    (built with no base URL) can draw it."""
    def svg(m):
        return f'<figure class="fig">{(DOCS / m[1]).read_text(encoding="utf-8").strip()}</figure>'
    return re.sub(r'<p><img alt="[^"]*" src="(img/[\w.-]+\.svg)" ?/?></p>', svg, body)


def walkthrough_html(text):
    text = GEN.sub(lambda m: f"\n\n{m[2].strip()}\n\n", text)
    body, md = convert(text)
    ids = set(re.findall(r'id="([^"]+)"', body))
    if broken := [l for l in re.findall(r'href="#([^"]+)"', body) if l not in ids]:
        fail(f"broken internal links: {broken}")
    inner = re.sub(r'^<div class="toc">\s*|\s*</div>\s*$', "", md.toc.strip())
    body = body.replace("<hr />", f'<nav class="toc"><div class="ttl">Contents</div>{inner}</nav><hr />', 1)
    title = re.search(r"^# (.+)$", text, re.M)[1]
    eyebrow = "Cuevik Plugins · Walkthrough"
    body = shape(body, eyebrow, f"{eyebrow} · Generated from {WALK.name} by docs/guides/build_docs.py")
    return title, page_html(title, body, generator="docs/guides/build_docs.py")


def overview_html(text):
    body, _ = convert(text)
    title = re.search(r"^# (.+)$", text, re.M)[1]
    return title, page_html(title, shape(body, "Cuevik Plugins · Overview", None, overview=True), OVERVIEW_CSS)


def pdf(browser, html, out, footer):
    pg = browser.new_page()
    pg.set_content(html)
    pg.wait_for_load_state("load")
    pg.evaluate("document.fonts.ready")
    pg.emulate_media(media="print")
    # a table or card wider than its box is clipped silently in the PDF, so stop the build instead
    if clipped := pg.evaluate("[...document.querySelectorAll('.tbl,.card-box,figure.fig')]"
                              ".filter(e => e.scrollWidth > e.clientWidth + 1).map(e => e.innerText.slice(0, 40))"):
        fail(f"{out.name}: content is wider than its box and would be clipped: {clipped}")
    pg.pdf(path=str(out), format="A4", print_background=True, prefer_css_page_size=True,
           display_header_footer=True, header_template="<span></span>",
           footer_template=('<div style="font:8px Arial,sans-serif;color:#676767;width:100%;padding:0 14mm;display:flex;justify-content:space-between">'
                            f'<span>{H.escape(footer)}</span><span><span class="pageNumber"></span> / <span class="totalPages"></span></span></div>'))
    pg.close()
    print(f"wrote {out.name}")


def build(walk, over, d, t1, t2, out=None):
    """Write the HTML and PDFs into out (default: next to the sources)."""
    from playwright.sync_api import sync_playwright
    out = out or DOCS
    w_title, w_html = walkthrough_html(walk)
    o_title, o_html = overview_html(over)
    walk_html, over_html = out / WALK.with_suffix(".html").name, out / OVER.with_suffix(".html").name
    walk_html.write_text(w_html, encoding="utf-8", newline="\n")
    over_html.write_text(o_html, encoding="utf-8", newline="\n")
    print(f"wrote {walk_html.name}\nwrote {over_html.name}")
    with sync_playwright() as p:
        b = p.chromium.launch(channel="chrome")
        pdf(b, w_html, out / WALK.with_suffix(".pdf").name, w_title)
        pdf(b, o_html, out / OVER.with_suffix(".pdf").name, "Cuevik Plugins · Overview")
        b.close()


def pdf_text(path):
    """A PDF's text with all whitespace removed, so only the characters are compared."""
    import pymupdf
    with pymupdf.open(path) as doc:
        return re.sub(r"\s+", "", "".join(page.get_text() for page in doc))


def verify_built(walk, over, d, t1, t2):
    """Fail unless the committed HTML and PDFs are what the sources build today."""
    import tempfile
    stale = []
    with tempfile.TemporaryDirectory() as tmp:
        fresh = Path(tmp)
        build(walk, over, d, t1, t2, out=fresh)
        for made in sorted(fresh.iterdir()):
            have = DOCS / made.name
            if not have.is_file():
                stale.append(f"{made.name} is missing")
            elif made.suffix == ".html":
                if made.read_bytes() != have.read_bytes().replace(b"\r\n", b"\n"):
                    stale.append(f"{made.name} differs from a fresh build")
            else:
                a, b = pdf_text(made), pdf_text(have)
                if a != b:
                    at = next((i for i, (x, y) in enumerate(zip(a, b)) if x != y), min(len(a), len(b)))
                    stale.append(f"{made.name} text differs from a fresh build near: ...{b[max(0, at - 30):at + 30]}... "
                                 f"(fresh: ...{a[max(0, at - 30):at + 30]}...)")
    if stale:
        fail("the guides are not built from their sources: " + "; ".join(stale)
             + ". Run: python docs/guides/build_docs.py, and commit the result")
    print("committed guides match a fresh build")


def main():
    ap = argparse.ArgumentParser(description="Build the Cuevik Plugins guides.")
    ap.add_argument("--write", action="store_true", help="refresh the generated blocks and status tags in the .md sources")
    ap.add_argument("--check", action="store_true", help="run the checks only; write nothing")
    ap.add_argument("--release", action="store_true", help="require exact plugin versions")
    ap.add_argument("--verify-built", action="store_true",
                    help="rebuild into a temp folder and compare with the committed HTML and PDFs; write nothing")
    args = ap.parse_args()
    d = load()
    walk, over = WALK.read_text(encoding="utf-8"), OVER.read_text(encoding="utf-8")
    t1, t2 = command_table(walk, T1, 3, status=True), command_table(walk, T2, 5)
    checks(walk, over, d, t1, t2, args.release)
    walk, over = sync(walk, over, d, t1, t2, args.write)
    if args.check:
        print("checks passed")
        return
    if args.verify_built:
        verify_built(walk, over, d, t1, t2)
        return
    build(walk, over, d, t1, t2)
    print("guides in sync with the plugins")


if __name__ == "__main__":
    main()
