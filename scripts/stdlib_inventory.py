"""Refresh the checked-in API inventory with a selected MufiZ executable."""

import argparse
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def inventory(text):
    modules = {}
    entries = None
    current = None
    for line in text.splitlines():
        heading = re.fullmatch(r"=== (\w+) Module ===", line)
        if heading:
            entries = modules.setdefault(heading[1], {})
            current = None
            continue
        if entries is None:
            continue
        signature = re.fullmatch(r"(\w+)\(.*\) -> .+", line)
        if signature:
            current = {"name": signature[1], "signature": line, "description": "", "examples": []}
            entries[signature[1]] = current
        elif current and line.startswith("    "):
            current["examples"].append(line.strip())
        elif current and line.startswith("  ") and not current["description"]:
            current["description"] = line.strip()
    if not modules or any(not entries for entries in modules.values()):
        raise ValueError("MufiZ did not report a complete API inventory.")
    return {name: sorted(entries.values(), key=lambda entry: entry["name"]) for name, entries in modules.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mufiz", help="Path to the MufiZ executable")
    args = parser.parse_args()

    def run(*options):
        return subprocess.check_output(
            [args.mufiz, *options], stderr=subprocess.STDOUT, text=True,
        )

    data = {"version": run("--version").strip(), "modules": inventory(run("--full-stdlib", "--docs"))}
    (ROOT / "specs/reference/stdlib-inventory.json").write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
