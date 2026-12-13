#!/usr/bin/env bash
# Build the release toolchain with the same deployment floor as the old bundles.
set -euo pipefail

prefix=$(cd "$(dirname "$1")" && pwd -P)/$(basename "$1")
export MACOSX_DEPLOYMENT_TARGET=14.0
otp_version=28.5.0.6
openssl_version=3.5.8
elixir_version=1.19.7
cpus=$(sysctl -n hw.logicalcpu)
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
cd "$work"

fetch() {
  local url=$1 sum=$2 file=${1##*/}
  curl --fail --silent --show-error --location --retry 3 -o "$file" "$url"
  printf '%s  %s\n' "$sum" "$file" | shasum -a 256 --check
}

fetch "https://github.com/openssl/openssl/releases/download/openssl-$openssl_version/openssl-$openssl_version.tar.gz" \
  a8f84a39918ec6415ce765d9b429d313ba97b8143169c172e734b9514464f5b2
fetch "https://github.com/erlang/otp/releases/download/OTP-$otp_version/otp_src_$otp_version.tar.gz" \
  49d7a75e906334af54ae336ba53fc4e6ad100645e8e7efd3be008de284dab3ba
fetch "https://github.com/elixir-lang/elixir/releases/download/v$elixir_version/elixir-otp-28.zip" \
  3e76be45d819bc65f238ac308ad29bcc91e06effeb6508a92f57dd65f48371e5c

case $(uname -m) in
  arm64) ssl_target=darwin64-arm64-cc ;;
  x86_64) ssl_target=darwin64-x86_64-cc ;;
  *) echo "Unsupported macOS architecture" >&2; exit 1 ;;
esac

tar -xzf "openssl-$openssl_version.tar.gz"
(
  cd "openssl-$openssl_version"
  ./Configure "$ssl_target" no-shared no-tests --prefix="$work/ssl" --libdir=lib
  make -j"$cpus" build_sw
  make install_sw
)

tar -xzf "otp_src_$otp_version.tar.gz"
(
  cd "otp_src_$otp_version"
  ./configure --prefix="$prefix/otp" --with-ssl="$work/ssl" --disable-dynamic-ssl-lib \
    --without-wx --without-javac --without-odbc
  ERLC_USE_SERVER=true make -j"$cpus"
  make install
)
unzip -q elixir-otp-28.zip -d "$prefix/elixir"
cp "openssl-$openssl_version/LICENSE.txt" "$prefix/openssl-LICENSE.txt"
"$prefix/otp/bin/erl" -noshell -eval '{ok, _} = application:ensure_all_started(crypto), halt(0).'
