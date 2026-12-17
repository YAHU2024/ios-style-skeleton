"""Audit Git-visible source files and optionally both release APKs."""
import argparse
import hashlib
from pathlib import Path
import re
import subprocess
import zipfile
import zlib

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--apk", action="store_true")
args = parser.parse_args()
raw = subprocess.check_output(
    ["git", "ls-files", "-co", "--exclude-standard", "-z"], cwd=root
)
files = set(raw.decode("utf8").split("\0")) - {""}
notices = {
    "LICENSE", "NOTICE.md", "THIRD_PARTY_NOTICES.md", "OFL.txt",
    "plugins/prism_ui/NOTICE", "licenses/Components.txt", "licenses/Rust.txt",
}
required = notices | {
    "README.md", "SOURCES.md", "example/NOTICE.txt", "licenses/HatScripts.txt", "plugins/rust_api/LICENSE",
    "plugins/dynamic_color/LICENSE", "plugins/code_forge/LICENSE",
    "plugins/prism_ui/LICENSE", "packages/status_trailing/LICENSE",
    "assets/images/panels.png", "assets/fonts/JetBrainsMono-Regular.ttf",
}
legacy = re.compile(
    r"assets/(images/(avatar/|services/|icon\.(png|ico))|data/(GEOIP\.metadb|GEOSITE\.dat)|fonts/Twemoji)",
    re.I,
)
private = re.compile(
    r"(^|/)(\.env(\..*)?|key\.properties|local\.properties|\.local|evidence|archive|snapshots|build)(/|$)"
    r"|\.(apk|aab|keystore|jks|p12|pem|zip|7z|rar)$", re.I,
)
placeholder = b"TODO: Add your license here"
errors = []
for name in sorted(required):
    path = root / name
    if name not in files or not path.is_file() or not path.stat().st_size:
        errors.append(f"Missing distribution file: {name}")
    elif placeholder in path.read_bytes():
        errors.append(f"License placeholder: {name}")
for name in sorted(files):
    if legacy.search(name) or private.search(name):
        errors.append(f"Review file: {name}")
    path = root / name
    if not path.is_file():
        continue
    if name.startswith(("arb/", "lib/l10n/")) and re.search(
        rb"flclash|concord", path.read_bytes(), re.I
    ):
        errors.append(f"Review product localization: {name}")
    if path.suffix in {".dart", ".yaml"} and legacy.search(path.read_text("utf8")):
        errors.append(f"Old resource reference: {name}")
print(f"Checked {len(files)} Git-visible paths")


def inspect(base):
    apk = root / base / "build/app/outputs/flutter-apk/app-release.apk"
    prefix = "assets/flutter_assets/"
    with zipfile.ZipFile(apk) as archive:
        names = set(archive.namelist())
        for name in sorted(names):
            if legacy.search(name) or "/assets/images/tray/" in name:
                errors.append(f"{base}: unexpected Android asset: {name}")
        bundled = zlib.decompress(archive.read(prefix + "NOTICES.Z"), 47)
        for package in [b"prism_ui", b"status_trailing", b"GNU GENERAL PUBLIC LICENSE"]:
            if package not in bundled:
                errors.append(f"{base}: missing {package!r} in Flutter notices")
        if placeholder in bundled:
            errors.append(f"{base}: unresolved Flutter license placeholder")
        if base == "example":
            name = prefix + "NOTICE.txt"
            if name not in names or archive.read(name) != (root / "example/NOTICE.txt").read_bytes():
                errors.append("Missing or stale example notices")
        if base == ".":
            for name in sorted(notices | {"assets/images/panels.png", "assets/fonts/JetBrainsMono-Regular.ttf"}):
                if prefix + name not in names or archive.read(prefix + name) != (root / name).read_bytes():
                    errors.append(f"Missing or stale asset: {name}")
            for name in ["plugins/code_forge/LICENSE", "plugins/rust_api/LICENSE"]:
                if (root / name).read_bytes().replace(b"\r\n", b"\n").strip() not in bundled.replace(b"\r\n", b"\n"):
                    errors.append(f"Missing plugin license: {name}")
        print(apk.relative_to(root), hashlib.sha256(apk.read_bytes()).hexdigest())


if args.apk:
    for base in [".", "example"]:
        inspect(base)
if errors:
    raise SystemExit("\n".join(errors))
print("Distribution checks passed")
