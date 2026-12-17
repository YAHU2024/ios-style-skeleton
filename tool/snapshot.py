"""Save source from a Git working tree, including new files. Python 3.11+."""
import hashlib
from pathlib import Path
import subprocess
import sys
import zipfile


def digest(stream):
    return hashlib.file_digest(stream, "sha256").hexdigest()


root = Path(__file__).resolve().parents[1]
if len(sys.argv) != 2:
    raise SystemExit("Usage: python tool/snapshot.py <new-directory>")
out = Path(sys.argv[1]).resolve()
if out.is_relative_to(root):
    raise SystemExit("Choose an output folder outside the source tree.")
if not (root / ".git").exists():
    raise SystemExit("Run from a Git checkout.")
raw = subprocess.check_output(
    ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
    cwd=root,
)
files = {}
for name in sorted(set(raw.decode("utf8").split("\0")) - {""}):
    path = root / name
    if not path.exists():
        continue
    if path.is_symlink() or not path.resolve().is_relative_to(root) or not path.is_file():
        raise SystemExit(f"Unexpected entry: {name}")
    if (set(Path(name).parts) & {".local", ".dart_tool", "build", "target", ".gradle"}
            or path.suffix.lower() in {".keystore", ".jks", ".p12", ".pem", ".apk"}
            or path.name in {"local.properties", "key.properties", ".env"}):
        raise SystemExit(f"Review tracked local file: {name}")
    with path.open("rb") as stream:
        files[name] = digest(stream)
for required in ("AGENTS.md", "pubspec.lock", "example/pubspec.lock", "LICENSE",
                 "NOTICE.md", "THIRD_PARTY_NOTICES.md", "OFL.txt", "SOURCES.md",
                 "example/NOTICE.txt", "licenses/HatScripts.txt",
                 "licenses/Components.txt", "licenses/Rust.txt", "docs/design/index.html", "android/gradle/wrapper/gradle-wrapper.jar",
                 "plugins/rust_api/rust/Cargo.lock"):
    if required not in files:
        raise SystemExit(f"Missing required input: {required}")
out.mkdir(parents=True, exist_ok=False)
dest = out / "source.zip"
with zipfile.ZipFile(dest, "x", zipfile.ZIP_DEFLATED) as archive:
    for name in files:
        archive.write(root / name, name)
with zipfile.ZipFile(dest) as archive:
    for name, expected in files.items():
        with archive.open(name) as stream:
            if digest(stream) != expected:
                raise SystemExit(f"Snapshot mismatch: {name}")
with dest.open("rb") as stream:
    rows = [f"{digest(stream)}  source.zip"]
rows.extend(f"{value}  {name}" for name, value in files.items())
(out / "source.sha256").write_text("\n".join(rows) + "\n", encoding="utf8")
print(len(files), rows[0])