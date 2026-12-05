"""Check the EES-331 example and its archived evidence."""
import hashlib
import json
from pathlib import Path


def sha256_file(path: Path) -> str:
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def main() -> None:
    example = Path(__file__).resolve().parent
    repo = example.parents[1]
    manifest = json.loads((example / "manifest.json").read_text(encoding="utf-8"))
    core = manifest["canonical_core"]
    entries = {
        f'{core["root"]}/{name}': digest
        for name, digest in core["files"].items()
    }
    for item in manifest["archived_files"]:
        path = repo / item["path"]
        if path.stat().st_size != item["bytes"]:
            raise SystemExit(f"Size mismatch: {item['path']}")
        entries[item["path"]] = item["sha256"]
    for name, expected in entries.items():
        if sha256_file(repo / name) != expected:
            raise SystemExit(f"SHA-256 mismatch: {name}")
    print(f"Verified {len(entries)} files against the EES-331 manifest.")


if __name__ == "__main__":
    main()
