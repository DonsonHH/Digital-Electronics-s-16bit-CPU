"""Check the original Pre1–Pre5 files and Pre6 board evidence. Python 3.11+."""

import argparse
import hashlib
import json
import re
from pathlib import Path, PurePosixPath

REPO = Path(__file__).resolve().parents[1]
SNAPSHOT = REPO / "docs/archive/上传快照清单.json"


def check_file(root: Path, name: str, digest: str, size: int | None = None) -> None:
    # Pre6 receipts use Windows separators even when checked on Linux.
    relative = PurePosixPath(name.replace("\\", "/"))
    path = root / relative
    if relative.is_absolute() or not path.resolve().is_relative_to(root.resolve()):
        raise ValueError(f"Invalid path in manifest: {name}")
    if size is not None and path.stat().st_size != size:
        raise ValueError(f"Size mismatch: {path}")
    with path.open("rb") as stream:
        actual = hashlib.file_digest(stream, "sha256").hexdigest()
    if actual != digest.lower():
        raise ValueError(f"SHA-256 mismatch: {path}")


def verify_lab(root: Path) -> None:
    snapshot = json.loads(SNAPSHOT.read_bytes())
    groups = {
        row["group"]: row["files"]
        for row in snapshot["source_groups"]
        if re.fullmatch(r"Pre[1-5]_.+", row["group"])
    }
    if {name.split("_")[0] for name in groups} != {f"Pre{n}" for n in range(1, 6)}:
        raise ValueError("The snapshot must cover Pre1 through Pre5")
    for group, expected in groups.items():
        entries = [row for row in snapshot["files"] if row["source_group"] == group]
        if len(entries) != expected or len({r["path"] for r in entries}) != expected:
            raise ValueError(f"Incorrect file count or duplicate path in {group}")
        for row in entries:
            if not row["path"].startswith(group + "/"):
                raise ValueError(f"Incorrect group for {row['path']}")
            check_file(root / "lab", row["path"], row["sha256"], row["bytes"])
        print(f"{group}: {expected} files verified")


def verify_pre6(root: Path) -> None:
    pre6 = root / "Pre6_CPU集成与验证"
    data = pre6 / "板上可视化验证/data"
    delivery = json.loads((data / "delivery_acceptance.json").read_bytes())["files"]
    records = json.loads((data / "material_evidence.json").read_bytes())["records"]
    if len(delivery) != 4 or set(records) != {
        "simulation", "negative", "display", "implementation", "hardware", "button"
    }:
        raise ValueError("Incomplete Pre6 board evidence")
    for name, digest in delivery.items():
        check_file(pre6, name, digest)
    for record in records.values():
        check_file(pre6, record["record"], record["sha256"])
    print(f"Pre6: {len(delivery)} deliverables and {len(records)} run records verified")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root", type=Path, default=REPO,
        help="repository or course directory containing lab and Pre6",
    )
    args = parser.parse_args()
    try:
        verify_lab(args.root)
        verify_pre6(args.root)
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"Verification failed: {error}\n")


if __name__ == "__main__":
    main()
