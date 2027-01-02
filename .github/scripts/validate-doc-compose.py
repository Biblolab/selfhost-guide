#!/usr/bin/env python3
"""Validate every ```yaml compose block in the docs with `docker compose config`."""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DOCS = [ROOT / "docs" / "apps-guide.md", ROOT / "docs" / "phone-guide.md"]
BLOCK_RE = re.compile(r"```yaml\s*\n(.*?)```", re.S)
VAR_RE = re.compile(r"\$\{([A-Za-z_][A-Za-z0-9_]*)")
EXTERNAL_NET_RE = re.compile(r"^\s+external:\s*true\s*$")
NET_KEY_RE = re.compile(r"^  ([A-Za-z0-9_.-]+):\s*$")


def external_networks(block: str) -> set[str]:
    networks: set[str] = set()
    in_networks = False
    current = None
    for line in block.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if not line.startswith((" ", "\t")):
            in_networks = line.strip() == "networks:"
            current = None
            continue
        if not in_networks:
            continue
        match = NET_KEY_RE.match(line)
        if match:
            current = match.group(1).strip("\"'")
        elif current and EXTERNAL_NET_RE.match(line):
            networks.add(current)
    return networks


def env_file_paths(block: str) -> list[str]:
    paths: list[str] = []
    in_env_file = False
    for line in block.splitlines():
        stripped = line.strip()
        if stripped == "env_file:":
            in_env_file = True
            continue
        if in_env_file:
            if stripped.startswith("- "):
                paths.append(stripped[2:].strip().strip("\"'"))
            else:
                in_env_file = False
        inline = re.match(r"^env_file:\s*(\S+)\s*$", stripped)
        if inline:
            paths.append(inline.group(1).strip("\"'"))
    return paths


def ensure_network(name: str, created: set[str]) -> None:
    result = subprocess.run(
        ["docker", "network", "create", name],
        text=True,
        capture_output=True,
    )
    if result.returncode == 0:
        created.add(name)
        print(f"  created temporary network {name}")
    elif "already exists" not in result.stderr.lower():
        raise RuntimeError(f"docker network create {name} failed: {result.stderr.strip()}")


def main() -> int:
    created_networks: set[str] = set()
    failures: list[str] = []
    checked = 0
    try:
        for doc in DOCS:
            text = doc.read_text()
            blocks = BLOCK_RE.findall(text)
            if not blocks:
                print(f"no compose blocks found in {doc.relative_to(ROOT)}")
                continue
            for index, block in enumerate(blocks, start=1):
                label = f"{doc.relative_to(ROOT)} block {index}"
                with tempfile.TemporaryDirectory(prefix="compose-doc-") as tmp_dir:
                    tmp = Path(tmp_dir)
                    compose = tmp / "compose.yaml"
                    compose.write_text(block)

                    variables = sorted(set(VAR_RE.findall(block)))
                    env_lines = [f"{name}=dummy" for name in variables] or ["DUMMY=1"]
                    (tmp / ".env").write_text("\n".join(env_lines) + "\n")

                    for rel in env_file_paths(block):
                        if rel.startswith("/"):
                            continue
                        target = (tmp / rel).resolve()
                        if target != tmp.resolve() and tmp.resolve() not in target.parents:
                            continue
                        target.parent.mkdir(parents=True, exist_ok=True)
                        if not target.exists():
                            target.write_text("DUMMY=1\n")

                    for name in external_networks(block):
                        ensure_network(name, created_networks)

                    result = subprocess.run(
                        [
                            "docker",
                            "compose",
                            "--project-directory",
                            str(tmp),
                            "--env-file",
                            str(tmp / ".env"),
                            "-f",
                            str(compose),
                            "config",
                            "-q",
                        ],
                        cwd=tmp,
                        text=True,
                        capture_output=True,
                        timeout=120,
                    )
                    checked += 1
                    if result.returncode != 0:
                        message = (result.stderr or result.stdout).strip()
                        failures.append(f"{label}: {message}")
                        print(f"FAIL {label}")
                        print(message)
                    else:
                        print(f"OK   {label}")
    finally:
        for name in sorted(created_networks):
            subprocess.run(["docker", "network", "rm", name], capture_output=True, text=True)

    print(f"\nvalidated {checked} compose block(s)")
    if failures:
        print(f"{len(failures)} failed", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
