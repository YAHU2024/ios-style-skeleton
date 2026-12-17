"""Validate the design gallery and local documentation, even outside Git."""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
design = root / "docs/design"
errors = []
count = 0


def check(base, path):
    global count
    if not path or path.startswith(("https:", "http:", "#", "mailto:")):
        return
    count += 1
    target = (base / path.split("#")[0]).resolve()
    if not target.is_relative_to(root) or not target.exists():
        errors.append(f"{base.relative_to(root)} -> {path}")
    elif "#L" in path and path.rpartition("#L")[2].isdigit():
        if int(path.rpartition("#L")[2]) > len(target.read_bytes().splitlines()):
            errors.append(f"Invalid line anchor: {path}")


for doc in [*root.glob("*.md"), *(root / "docs").rglob("*.md")]:
    for path in re.findall(r"\]\(([^)]+)\)", doc.read_text("utf8")):
        check(doc.parent, path)

html = (design / "index.html").read_text("utf8")
for link in re.findall(r'href="([^"]+)"', html):
    if "'+" not in link:
        check(design, link)
records, _ = json.JSONDecoder().raw_decode(html.split("const records=", 1)[1])
catalog = (design / "catalog.txt").read_text("utf8").splitlines()
if not records or ["|".join(row[:-1]) for row in records] != catalog:
    errors.append("Gallery and catalog.txt disagree")
for *_, source, image in records:
    check(root, source)
    check(design, image)
    if not image.startswith("images/"):
        errors.append(f"External image: {image}")
if errors:
    raise SystemExit("\n".join(errors))
print(f"OK: {count} local references, {len(records)} gallery records")