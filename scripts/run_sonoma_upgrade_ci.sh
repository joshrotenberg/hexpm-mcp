#!/usr/bin/env bash
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }

if (( $# < 1 || $# > 3 )); then
  fail "Usage: $0 FROM_TAG [TO_TAG] [WORKFLOW_REF]"
fi
from_tag=$1
to_tag=${2:-}
workflow_ref=${3:-main}
tag_pattern='^v[0-9]+\.[0-9]+\.[0-9]+$'
if [[ ! $from_tag =~ $tag_pattern || ( -n $to_tag && ! $to_tag =~ $tag_pattern ) || $from_tag == "$to_tag" ]]; then
  fail "Use two different release tags such as v0.3.13 and v0.3.14. Omit TO_TAG to test latest."
fi

[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] || fail "An Apple Silicon Mac is required."
command -v tart >/dev/null || fail "Install Tart before running the Sonoma check."
command -v gh >/dev/null || fail "Install the GitHub CLI and sign in as a repository admin."

repo=joshrotenberg/hexpm-mcp
workflow=sonoma-installer-upgrade.yml
image=ghcr.io/cirruslabs/macos-sonoma-base@sha256:e2ebdfc4d354b336fe00d729c11a8136a019b8046f41cc183a2fe51b85d18f49
export TART_HOME=${TART_HOME:-"$HOME/Library/Caches/hexpm-mcp/sonoma-tart"}
export TART_NO_AUTO_PRUNE=1

gh api "repos/$repo/contents/.github/workflows/$workflow?ref=main" --silent ||
  fail "The Sonoma workflow must be on main before it can be dispatched."
download=$(gh api "repos/$repo/actions/runners/downloads" --jq \
  '.[] | select(.os == "osx" and .architecture == "arm64") | [.download_url, .sha256_checksum] | @tsv')
IFS=$'\t' read -r runner_url runner_sha <<< "$download"
if [[ $runner_url != https://github.com/actions/runner/releases/download/* || ! $runner_sha =~ ^[0-9a-f]{64}$ ]]; then
  fail "GitHub did not return a macOS arm64 runner download and SHA-256 checksum."
fi

session=$(uuidgen | tr '[:upper:]' '[:lower:]')
runner_name="hexpm-sonoma-$session"
runner_query="repos/$repo/actions/runners"
logs=$(mktemp -d "${TMPDIR:-/tmp}/hexpm-sonoma.XXXXXX")
vm_created=false
vm_pid=
runner_pid=
run_id=

runner_field() {
  gh api --method GET "$runner_query" -f "name=$runner_name" \
    --jq ".runners[] | select(.name == \"$runner_name\") | .$1"
}

cleanup() {
  local status=$? remaining
  trap - EXIT
  if (( status != 0 )) && [[ -n $run_id ]]; then
    gh run cancel -R "$repo" "$run_id" >/dev/null 2>&1 || true
  fi
  if [[ -n $vm_pid ]]; then
    tart stop "$runner_name" --timeout 15 >/dev/null 2>&1 || kill "$vm_pid" 2>/dev/null || true
    wait "$vm_pid" 2>/dev/null || true
  fi
  if [[ -n $runner_pid ]]; then
    wait "$runner_pid" 2>/dev/null || true
    if remaining=$(runner_field id); then
      if [[ -n $remaining ]]; then
        if ! gh api --method DELETE "$runner_query/$remaining" --silent; then
          remaining=$(runner_field id) || status=1
          [[ -z $remaining ]] || status=1
        fi
      fi
    else
      status=1
    fi
  fi
  if [[ $vm_created == true ]]; then
    tart delete "$runner_name" || status=1
  fi
  if (( status != 0 )); then
    printf 'VM and runner logs are in %s\n' "$logs" >&2
  fi
  exit "$status"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

tart clone "$image" "$runner_name"
vm_created=true
tart run --no-graphics "$runner_name" > "$logs/vm.log" 2>&1 &
vm_pid=$!
deadline=$((SECONDS + 120))
until tart exec "$runner_name" /bin/sh -c ':' >/dev/null 2>&1; do
  kill -0 "$vm_pid" 2>/dev/null || fail "The Sonoma VM stopped before booting."
  (( SECONDS < deadline )) || fail "Timed out waiting for the Sonoma guest agent."
  sleep 2
done

# Keep the repository's GitHub CLI credentials on the host.
tart exec -i "$runner_name" /bin/sh -c 'umask 077; cat > /private/tmp/hexpm-setup-runner.sh' <<'GUEST'
#!/usr/bin/env bash
set -euo pipefail
repo=$1
name=$2
url=$3
digest=$4
[[ $(sw_vers -productVersion) == 14.* && $(uname -m) == arm64 ]]
cd "$(mktemp -d)"
curl -fsSL --retry 3 "$url" -o runner.tar.gz
printf '%s  runner.tar.gz\n' "$digest" | shasum -a 256 -c -
tar -xzf runner.tar.gz
IFS= read -r registration_token
./config.sh --url "https://github.com/$repo" --token "$registration_token" \
  --name "$name" --labels "$name" --no-default-labels --unattended --ephemeral
unset registration_token
exec ./run.sh
GUEST

(
  gh api --method POST "$runner_query/registration-token" --jq .token |
    tart exec -i "$runner_name" /bin/bash -lc 'exec /bin/bash "$@"' bash \
      /private/tmp/hexpm-setup-runner.sh "$repo" "$runner_name" "$runner_url" "$runner_sha"
) > "$logs/runner.log" 2>&1 &
runner_pid=$!

deadline=$((SECONDS + 120))
until [[ $(runner_field status) == online ]]; do
  kill -0 "$runner_pid" 2>/dev/null || fail "The Sonoma runner stopped before registering."
  (( SECONDS < deadline )) || fail "Timed out waiting for the Sonoma runner to register."
  sleep 3
done

run_id=$(gh api --method POST "repos/$repo/actions/workflows/$workflow/dispatches" \
  -f "ref=$workflow_ref" -F return_run_details=true \
  -f "inputs[session]=$session" -f "inputs[from_tag]=$from_tag" -f "inputs[to_tag]=$to_tag" \
  --jq .workflow_run_id)
[[ $run_id =~ ^[0-9]+$ ]] || fail "GitHub did not return a workflow run ID."
printf 'Watching https://github.com/%s/actions/runs/%s\n' "$repo" "$run_id"

deadline=$((SECONDS + 120))
until [[ $(gh api "repos/$repo/actions/runs/$run_id/jobs" \
  --jq "[.jobs[] | select(.runner_name == \"$runner_name\")] | length") == 1 ]]; do
  (( SECONDS < deadline )) || fail "The workflow did not pick up the Sonoma runner."
  sleep 3
done
gh run watch -R "$repo" "$run_id" --exit-status
