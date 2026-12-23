#!/usr/bin/env bash
set -euo pipefail

before=v0.3.13
after=v0.3.14
repo=joshrotenberg/hexpm-mcp
version=$(sw_vers -productVersion)
sw_vers
uname -m
if [[ ${version%%.*} != 14 ]]; then
  echo "This smoke test requires a macOS 14 guest" >&2
  exit 1
fi

upgrade_dir=$(mktemp -d)
trap 'rm -rf "$upgrade_dir"' EXIT
script_dir=$(cd "$(dirname "$0")" && pwd)
installer="$upgrade_dir/install.sh"
binary="$upgrade_dir/bin/hexpm_mcp"
export TINFOIL_CACHE_DIR="$upgrade_dir/cache"

curl -fsSL --retry 3 \
  "https://raw.githubusercontent.com/$repo/20960ba709f0d513f7cb9603ecbe8cb66286ccf6/scripts/install.sh" \
  -o "$installer"

probe() {
  python3 - "$script_dir" "$binary" "${1#v}" <<'PY'
import os
import sys

source, binary, expected = sys.argv[1:]
sys.path.insert(0, source)
from verify_release_asset import check, run_cli, stdio

cli = run_cli(binary, os.environ, "--version")
check(cli.returncode == 0 and cli.stdout.strip() == f"hexpm_mcp {expected}", cli)
version, tools = stdio(binary, os.environ, ["--transport", "stdio"], full=True)
check(version == expected, version)
check(len(tools) == 24, f"expected 24 tools, got {len(tools)}")
print(f"hexpm_mcp {version} returned {len(tools)} MCP tools and completed a live Hex lookup")
PY
}

/bin/sh "$installer" --version "$before" --install-dir "$upgrade_dir/bin" | tee "$upgrade_dir/before"
grep -Fxq 'Checksum OK.' "$upgrade_dir/before"
probe "$before"

/bin/sh "$installer" --install-dir "$upgrade_dir/bin" | tee "$upgrade_dir/upgrade"
grep -Fxq 'Resolving latest release...' "$upgrade_dir/upgrade"
grep -Fxq 'Checksum OK.' "$upgrade_dir/upgrade"
grep -Fxq "Installed hexpm_mcp $after to $binary" "$upgrade_dir/upgrade"
probe "$after"
