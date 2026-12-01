#!/usr/bin/env python3
"""Require a complete OpenSpec change in a pull request diff."""

from __future__ import annotations

import os
import re
import subprocess
import sys
from pathlib import Path


def changed_paths(base: str, head: str) -> set[str]:
    result = subprocess.run(
        ["git", "diff", "--name-only", "-z", f"{base}...{head}"],
        check=True,
        stdout=subprocess.PIPE,
    )
    return {path.decode("utf-8", errors="surrogateescape") for path in result.stdout.split(b"\0") if path}


def change_directory(path: str) -> str | None:
    parts = Path(path).parts
    if len(parts) < 4 or parts[:2] != ("openspec", "changes"):
        return None
    if parts[2] == "archive":
        return "/".join(parts[:4]) if len(parts) >= 5 else None
    return "/".join(parts[:3])


def qualifies(directory: str, changed: set[str]) -> tuple[bool, str]:
    proposal = f"{directory}/proposal.md"
    tasks = f"{directory}/tasks.md"
    if proposal not in changed or tasks not in changed:
        return False, "the PR must change both proposal.md and tasks.md"
    if not Path(proposal).is_file() or not Path(tasks).is_file():
        return False, "proposal.md and tasks.md must exist in the PR checkout"

    config = Path(directory, ".openspec.yaml")
    skip_specs = config.is_file() and re.search(
        r"(?m)^skip_specs:\s*true\s*(?:#.*)?$", config.read_text(encoding="utf-8")
    ) is not None
    has_changed_spec = any(
        path.startswith(f"{directory}/specs/") and path.endswith(".md") for path in changed
    )
    if not skip_specs and not has_changed_spec:
        return False, "the PR must change a spec delta or declare skip_specs: true"
    return True, ""


def main() -> int:
    base = os.environ.get("PR_BASE_SHA")
    head = os.environ.get("PR_HEAD_SHA")
    if not base or not head:
        print("PR_BASE_SHA and PR_HEAD_SHA are required", file=sys.stderr)
        return 2

    changed = changed_paths(base, head)
    candidates = sorted({directory for path in changed if (directory := change_directory(path))})
    failures: list[str] = []
    for directory in candidates:
        valid, reason = qualifies(directory, changed)
        if valid:
            print(f"OpenSpec change found: {directory}")
            return 0
        failures.append(f"- {directory}: {reason}")

    print(
        "This pull request must include a complete OpenSpec change under "
        "openspec/changes/<change>/ or openspec/changes/archive/<change>/. "
        "The PR diff must contain proposal.md and tasks.md, and either a spec delta "
        "or .openspec.yaml with skip_specs: true.",
        file=sys.stderr,
    )
    if failures:
        print("\nFound incomplete candidate(s):\n" + "\n".join(failures), file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
