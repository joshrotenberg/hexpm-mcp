#!/usr/bin/env bash
set -euo pipefail

before=${1:?Usage: verify_sonoma_upgrade.sh FROM_TAG [TO_TAG]}
target=${2:-}
repo=joshrotenberg/hexpm-mcp
if [[ $(sw_vers -productVersion) != 14.* ]]; then
  echo "This smoke test requires a macOS 14 guest." >&2
  exit 1
fi
sw_vers
uname -m

after=$target
if [[ -z $after ]]; then
  after=$(curl -fsSL --retry 3 "https://api.github.com/repos/$repo/releases/latest" |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])')
fi
tag_pattern='^v[0-9]+\.[0-9]+\.[0-9]+$'
if [[ ! $before =~ $tag_pattern || ! $after =~ $tag_pattern || $before == "$after" ]]; then
  echo "Expected two different release tags such as v0.3.13 and v0.3.14." >&2
  exit 1
fi

upgrade_dir=$(mktemp -d)
trap 'rm -rf "$upgrade_dir"' EXIT
script_dir=$(cd "$(dirname "$0")" && pwd)
installer="$upgrade_dir/install.sh"
binary="$upgrade_dir/bin/hexpm_mcp"
export TINFOIL_CACHE_DIR="$upgrade_dir/cache"

curl -fsSL --retry 3 "https://raw.githubusercontent.com/$repo/$after/scripts/install.sh" -o "$installer"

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
check(version == expected, (version, expected))
check(bool(tools), "tools/list returned no tools")
print(f"hexpm_mcp {version} returned {len(tools)} MCP tools and completed a live Hex lookup")
PY
}

/bin/sh "$installer" --version "$before" --install-dir "$upgrade_dir/bin" | tee "$upgrade_dir/before"
grep -Fxq 'Checksum OK.' "$upgrade_dir/before"
probe "$before"

if [[ -n $target ]]; then
  /bin/sh "$installer" --version "$after" --install-dir "$upgrade_dir/bin" | tee "$upgrade_dir/upgrade"
else
  /bin/sh "$installer" --install-dir "$upgrade_dir/bin" | tee "$upgrade_dir/upgrade"
  grep -Fxq 'Resolving latest release...' "$upgrade_dir/upgrade"
fi
grep -Fxq 'Checksum OK.' "$upgrade_dir/upgrade"
grep -Fxq "Installed hexpm_mcp $after to $binary" "$upgrade_dir/upgrade"
probe "$after"
