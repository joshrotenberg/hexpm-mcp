#!/bin/sh
# Run inside the Alpine BEAM build image for the current architecture.
set -eu
apk add --no-cache binutils build-base cargo git patchelf
mix local.hex --force
mix local.rebar --force
mix deps.get --only prod --check-locked
TINFOIL_RELEASE_TAR=1 mix release

export RUSTFLAGS="-C target-feature=+crt-static"
target=$(rustc -vV | awk '/^host:/ {print $2}')
cargo build --manifest-path tinfoil-spike/Cargo.toml --release --locked --workspace --target "$target"
tool="$PWD/tinfoil-spike/target/$target/release/tinfoil"
set -- "$PWD"/_build/prod/hexpm_mcp-*.tar.gz
test "$#" -eq 1
release=$1
stage=$(mktemp -d)
trap 'rm -r "$stage"' EXIT
mkdir -p "$stage/share/doc/hexpm_mcp" rehearsal
"$tool" pack "$release" --allow /lib --allow /usr/lib --strip-debug -o "$stage/hexpm_mcp"
cp LICENSE "$stage/"
cp README.md "$stage/share/doc/hexpm_mcp/"
stem=${release##*/}
archive="${stem%.tar.gz}-$TRIPLE.tar.gz"
tar -czf "rehearsal/$archive" -C "$stage" hexpm_mcp LICENSE share/doc/hexpm_mcp/README.md
(cd rehearsal && sha256sum "$archive" > "$archive.sha256")
elixir --version > rehearsal/toolchain.txt
"$tool" inspect "$stage/hexpm_mcp" >> rehearsal/toolchain.txt
