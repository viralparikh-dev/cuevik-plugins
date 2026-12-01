#!/usr/bin/env python3
"""Check that no Azure DevOps organization or project name other than a sample one is committed.

Usage:  python scripts/check-generic-names.py
Why:    org, project and repository names belong only in each project's .cuevik/config.json. The
        plugins and their contracts are shared: an example names Microsoft's sample names (contoso,
        Fabrikam) or a placeholder (<org>), never a real organization.

Checks every tracked text file for
  - an Azure DevOps URL (dev.azure.com/<org> or <org>.visualstudio.com) whose org is not a sample
  - a JSON "organization" or "project" value under a tracker or codeHost key, in any .json file,
    that is not a sample
Any finding exits non-zero.
"""
import json, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAMPLE = {"contoso", "fabrikam", "fabrikam web", "fabrikam-web", "<org>", "<project>", "<repo>",
          "o", "p", "r", "x"}
URL = re.compile(r"dev\.azure\.com/([^/\s\"'`)<>]+)|([A-Za-z0-9-]+)\.visualstudio\.com", re.I)
SKIP_SUFFIX = {".pdf", ".woff2", ".png", ".jpg"}

failures = []
files = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True).stdout.split()
for rel in files:
    path = ROOT / rel
    if path.suffix in SKIP_SUFFIX or not path.is_file():
        continue
    try:
        text = path.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError):
        continue
    for n, line in enumerate(text.splitlines(), 1):
        for m in URL.finditer(line):
            org = (m.group(1) or m.group(2) or "").lower()
            if org not in SAMPLE and not org.startswith("$") and not org.startswith("<"):
                failures.append(f"{rel}:{n}: Azure DevOps organization '{org}' is not a sample name")
    if path.suffix == ".json":
        try:
            data = json.loads(text)
        except ValueError:
            continue
        def walk(node):
            if isinstance(node, dict):
                for key, value in node.items():
                    if key in ("tracker", "codeHost") and isinstance(value, dict):
                        for k in ("project", "repository"):
                            v = value.get(k)
                            if isinstance(v, str) and v.lower() not in SAMPLE:
                                failures.append(f"{rel}: {key}.{k} '{v}' is not a sample name")
                    walk(value)
            elif isinstance(node, list):
                for item in node:
                    walk(item)
        walk(data)

for f in failures:
    print(f)
if failures:
    sys.exit(1)
print(f"generic-name checks passed ({len(files)} files)")
