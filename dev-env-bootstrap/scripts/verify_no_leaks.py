#!/usr/bin/env python3
"""Independent Outside Judge: Verify zero leakage of host PII, private project names,
hostnames, IPs, domains, or secret keys across all dev-env-bootstrap files.

Uses SHA-256 token prefixes + dynamic host discovery so the scanner itself never
stores plaintext personal identifiers in the repository."""

from __future__ import annotations

import hashlib
import os
import re
import socket
import sys
from pathlib import Path

SKILL_ROOT = Path(__file__).resolve().parents[1]

# 1. 16-hex-char SHA-256 prefixes of known private hostnames, usernames, emails, IPs, and project names
FORBIDDEN_TOKEN_HASHES = frozenset({
    "0b584c128fba363c",
    "16cb0401600e5b27",
    "1755372fbdb56ac0",
    "302a6ae52d7032ad",
    "43ad3341248861dc",
    "545edac8e40c9683",
    "6ec7725917f36e18",
    "7405e3ef4da7fd77",
    "740919a680598856",
    "75aaef739d576ef9",
    "79f9320a30aff393",
    "7bee3e3743945c74",
    "8171506299ffea21",
    "9fb791b22817ab52",
    "af1fc9c63967ab46",
    "bb8885c07b2278b2",
    "c26e0d38bc6a683d",
    "d0191340fa564e83",
    "d62d7f2d97a8a5d5",
    "e2c9955fcb01ba66",
    "e58225858a7a3881",
    "f047e1abd62b892c",
    "f10b13bfd463696f",
    "f5e83da26848e6c9",
    "f9b1164d3277b6fe",
    "fbd2d4f501c4166c",
    "ff7d84d8e6e50d00",
})

# Dynamically add current OS username and hostname hashes if non-generic
DYNAMIC_HASHES: set[str] = set()


def token_hash(value: str) -> str:
    return hashlib.sha256(value.lower().encode("utf-8")).hexdigest()[:16]


current_user = os.environ.get("USER", "").strip().lower()
if current_user and current_user not in {"root", "runner", "ubuntu", "debian", "developer", "user"}:
    DYNAMIC_HASHES.add(token_hash(current_user))

current_host = socket.gethostname().strip().lower()
if current_host and current_host not in {"localhost", "workstation", "local-workstation"}:
    DYNAMIC_HASHES.add(token_hash(current_host))

ALL_FORBIDDEN_HASHES = FORBIDDEN_TOKEN_HASHES | DYNAMIC_HASHES

# 2. High-risk live credential regex patterns (excluding RFC 6598 CIDR base 100.64.0.0)
SECRET_PATTERNS = (
    ("OpenAI/Anthropic/DeepSeek Secret Key", re.compile(r"\bsk-[A-Za-z0-9_-]{20,}\b")),
    ("GitHub PAT", re.compile(r"\bgh[pousr]_[A-Za-z0-9]{20,}\b")),
    ("Tailscale Auth Key", re.compile(r"\btskey-[A-Za-z0-9_-]{16,}\b")),
    ("Private Key Block", re.compile(r"-----BEGIN (?:(?:RSA|OPENSSH|EC) )?PRIVATE KEY-----")),
    (
        "Hardcoded Tailscale IP",
        re.compile(r"\b(?!100\.64\.0\.0\b)100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}\b"),
    ),
)

CANDIDATE_PATTERNS = (
    re.compile(r"[A-Za-z0-9_]+(?:[-.@][A-Za-z0-9_]+)+"),
    re.compile(r"[A-Za-z0-9_]{3,}"),
)


def scan_file(path: Path) -> list[str]:
    issues: list[str] = []
    rel = path.relative_to(SKILL_ROOT)
    text = path.read_text(encoding="utf-8", errors="ignore")
    for regex in CANDIDATE_PATTERNS:
        for match in regex.finditer(text):
            candidate = match.group(0)
            if token_hash(candidate) in ALL_FORBIDDEN_HASHES:
                line_no = text[: match.start()].count("\n") + 1
                issues.append(f"{rel}:{line_no}: forbidden personal/host identifier matched hash {token_hash(candidate)}")
    for label, regex in SECRET_PATTERNS:
        for match in regex.finditer(text):
            line_no = text[: match.start()].count("\n") + 1
            issues.append(f"{rel}:{line_no}: matched {label} pattern")
    return issues


def main() -> int:
    all_issues: list[str] = []
    scanned = 0
    for path in sorted(SKILL_ROOT.rglob("*")):
        if path.is_file():
            scanned += 1
            all_issues.extend(scan_file(path))
    if all_issues:
        print("FAIL: Privacy / secret leak check detected violations:", file=sys.stderr)
        for item in all_issues:
            print(f"  - {item}", file=sys.stderr)
        return 1
    print(f"PASS: Zero PII, private project names, hostnames, IPs, or secrets across {scanned} files.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
