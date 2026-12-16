"""Verify a release archive on a clean runner."""

import hashlib
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tarfile
import tempfile
import threading
import zipfile


def check(condition, message):
    if not condition:
        raise RuntimeError(message)


def receive(process):
    line = process.stdout.readline(1 << 20)
    check(line.endswith(b"\n"), f"incomplete MCP response: {line[:400]!r}")
    try:
        return json.loads(line)
    except json.JSONDecodeError as error:
        raise RuntimeError(f"non-JSON MCP output: {line[:400]!r}") from error


def send(process, method, params, request_id=None):
    message = {"jsonrpc": "2.0", "method": method, "params": params}
    if request_id is not None:
        message["id"] = request_id
    process.stdin.write(json.dumps(message).encode() + b"\n")
    process.stdin.flush()
    if request_id is None:
        return None
    reply = receive(process)
    check(reply.get("id") == request_id and "result" in reply, str(reply)[:500])
    return reply["result"]


def kill(process):
    if process.poll() is not None:
        return
    try:
        if sys.platform == "win32":
            process.kill()
        else:
            os.killpg(process.pid, signal.SIGKILL)
    except ProcessLookupError:
        pass


def stdio(binary, env, args, *, full):
    protocol = "2025-11-25"
    with tempfile.TemporaryFile() as stderr:
        process = subprocess.Popen(
            [binary, *args], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            stderr=stderr, start_new_session=sys.platform != "win32",
        )
        timeout = threading.Timer(25 if full else 6, kill, args=(process,))
        timeout.start()
        try:
            init = send(process, "initialize", {
                "protocolVersion": protocol,
                "capabilities": {},
                "clientInfo": {"name": "release-comparison", "version": "1"},
            }, 1)
            check(init["protocolVersion"] == protocol, init)
            check(init["serverInfo"]["name"] == "hexpm-mcp", init)
            send(process, "notifications/initialized", {})
            if full:
                catalog = send(process, "tools/list", {}, 2)
                check("nextCursor" not in catalog, catalog)
                info = send(process, "tools/call", {
                    "name": "info", "arguments": {"name": "tinfoil"},
                }, 3)
                check(not info.get("isError") and "# tinfoil" in info["content"][0]["text"], info)
            process.stdin.close()
            check(not process.stdout.read(4096), "unexpected output after EOF")
            check(process.wait() == 0, f"EOF exit status {process.returncode}")
            if full:
                return init["serverInfo"]["version"], catalog["tools"]
        except Exception:
            stderr.seek(0)
            if errors := stderr.read(4096):
                print(errors.decode(errors="replace"), file=sys.stderr)
            raise
        finally:
            timeout.cancel()
            kill(process)
            process.wait(timeout=5)
            process.stdout.close()
            process.stdin.close()


def run_cli(binary, env, *args):
    return subprocess.run(
        [binary, *args], env=env, capture_output=True, text=True, timeout=20,
    )


def extract_binary(archive, binary):
    if archive.suffix == ".zip":
        with zipfile.ZipFile(archive) as package:
            copy_package_files(package.open, binary)
    else:
        with tarfile.open(archive, "r:gz") as package:
            member = package.getmember(binary.name)
            check(member.isfile() and member.mode & 0o100, f"{archive.name} must contain an executable")
            copy_package_files(package.extractfile, binary)
    binary.chmod(0o755)


def copy_package_files(open_member, binary):
    docs = {"LICENSE": "LICENSE", "share/doc/hexpm_mcp/README.md": "README.md"}
    for member_name, source_name in docs.items():
        with open_member(member_name) as member:
            check(member.read().replace(b"\r\n", b"\n") == Path(source_name).read_bytes().replace(b"\r\n", b"\n"), f"unexpected {member_name}")
    with open_member(binary.name) as source, binary.open("xb") as target:
        shutil.copyfileobj(source, target)


def verify_installer(archive, root, binary, env, version):
    # Run the real installer against files from this Actions run. Use only a
    # temporary install directory and verify that it replaces an older file.
    mirror = root / "downloads"
    mirror.mkdir()
    shutil.copyfile(archive, mirror / archive.name)
    shutil.copyfile(archive.with_name(archive.name + ".sha256"), mirror / "checksums-sha256.txt")
    target = root / "installer output"
    target.mkdir()
    installed = target / binary.name
    installed.write_bytes(b"old executable")
    tools = root / "installer tools"
    tools.mkdir()
    tag = f"v{version}"
    install_env = dict(env, HEXPM_FIXTURE_ASSETS=str(mirror),
                       HEXPM_FIXTURE_BASE=f"https://github.com/joshrotenberg/hexpm-mcp/releases/download/{tag}/")
    if sys.platform == "win32":
        wrapper = tools / "install.ps1"
        wrapper.write_text("""param($Installer, $Tag, $Destination)
$ErrorActionPreference = "Stop"
function Invoke-WebRequest {
  param([string]$Uri, [string]$OutFile, [switch]$UseBasicParsing)
  if (!$Uri.StartsWith($env:HEXPM_FIXTURE_BASE)) { throw "unexpected download $Uri" }
  $name = ($Uri -split '/')[-1]
  Copy-Item -LiteralPath (Join-Path $env:HEXPM_FIXTURE_ASSETS $name) -Destination $OutFile
}
& $Installer -Version $Tag -InstallDir $Destination
""", encoding="utf-8")
        pwsh = shutil.which("pwsh")
        check(pwsh is not None, "PowerShell 7 is required to verify install.ps1")
        install_env["TEMP"] = str(root)
        argv = [pwsh, "-NoProfile", "-NonInteractive", "-File", str(wrapper),
                str(Path("scripts/install.ps1").resolve()), tag, str(target)]
    else:
        curl = tools / "curl"
        curl.write_text("""#!/bin/sh
set -eu
test "$1" = "-fsSL"
test "$2" = "-o"
case "$4" in
  "$HEXPM_FIXTURE_BASE"*) cp "$HEXPM_FIXTURE_ASSETS/${4##*/}" "$3" ;;
  *) echo "unexpected download $4" >&2; exit 1 ;;
esac
""", encoding="utf-8")
        curl.chmod(0o755)
        install_env["PATH"] = str(tools) + os.pathsep + env["PATH"]
        argv = ["sh", "scripts/install.sh", "--version", tag, "--install-dir", str(target)]
    result = subprocess.run(argv, env=install_env, text=True, capture_output=True, timeout=25)
    check(result.returncode == 0 and "Checksum OK." in result.stdout,
          f"installer failed: {result.stdout} {result.stderr}")
    check(installed.read_bytes() == binary.read_bytes(), "installer produced a different binary")
    result = run_cli(installed, env, "--version")
    check(result.returncode == 0 and result.stdout.strip() == f"hexpm_mcp {version}",
          f"installed binary failed: {result.stdout} {result.stderr}")


def verify_asset(assets, root, label, expected_names):
    suffix = "*.zip" if sys.platform == "win32" else "*.tar.gz"
    archive, = assets.glob(suffix)
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    checksum = archive.with_name(archive.name + ".sha256").read_bytes()
    check(checksum == f"{digest}  {archive.name}\n".encode("ascii"),
          f"{archive.name} requires a matching SHA-256 checksum with a single LF terminator")
    root.mkdir()
    home = root / "home"
    home.mkdir()
    binary = root / ("hexpm_mcp.exe" if sys.platform == "win32" else "hexpm_mcp")
    extract_binary(archive, binary)
    env = {
        "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
        "HOME": str(home),
        "XDG_CACHE_HOME": str(root / "cache"),
        "XDG_DATA_HOME": str(root / "data"),
        "TINFOIL_CACHE_DIR": str(root / "tinfoil-cache"),
        # HTTP startup fails quickly if an implicit stdio probe selects it.
        "HEXPM_MCP_PORT": "-1",
    }

    # Init only checks that the override exists during a dry run.
    codex = "/bin/sh"
    if sys.platform == "win32":
        system = Path(os.environ["SystemRoot"])
        env.update(SystemRoot=str(system), PATH=str(system / "System32"),
                   USERPROFILE=str(home), LOCALAPPDATA=str(home / "AppData" / "Local"),
                   TEMP=str(root), TMP=str(root))
        codex = str(system / "System32" / "where.exe")

    version, tools = stdio(binary, env, ["--transport", "stdio"], full=True)
    check(sorted(tool["name"] for tool in tools) == expected_names, f"{label} MCP catalog differs")
    result = run_cli(binary, env, "--version")
    check(result.returncode == 0 and result.stdout.strip() == f"hexpm_mcp {version}",
          f"{label} --version returned {result.returncode}: {result.stdout} {result.stderr}")

    stdio(binary, env, [], full=False)

    init = ["init", "--dry-run", "--host", "codex", "--codex-bin", codex, "--output", "json"]
    explicit = run_cli(binary, env, *init, "--binary", str(binary))
    check(explicit.returncode == 0 and json.loads(explicit.stdout)["status"] == "planned",
          f"{label} explicit init dry run failed: {explicit.stdout} {explicit.stderr}")
    implicit = run_cli(binary, env, *init)
    report = json.loads(implicit.stdout)
    check(implicit.returncode == 0 and report["status"] == "planned",
          f"{label} implicit init dry run failed: {implicit.stdout} {implicit.stderr}")
    check(Path(report["binary"]["source"]).samefile(binary), f"{label} init chose a different binary")
    print(f"| {label} | {binary.stat().st_size:,} | {archive.stat().st_size:,} | "
          "stdio | finds the wrapper |", flush=True)
    check(archive.name.startswith(f"hexpm_mcp-{version}-"), f"unexpected version in {archive.name}")
    verify_installer(archive, root, binary, env, version)
    return version


def main(inputs):
    fixture = json.loads(Path("test/fixtures/mcp_tool_catalog.json").read_text())
    names = sorted(tool["name"] for tool in fixture)
    print("## Release verification\n")
    print("| Packager | Executable bytes | Archive bytes | No-argument launch | Installer dry run |")
    print("| --- | ---: | ---: | --- | --- |")
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp).resolve()
        version = verify_asset(inputs, work / "release", "Tinfoil", names)
    print(f"\nhexpm-mcp {version} served all {len(names)} tools, "
          "completed a live Hex lookup, and passed both init dry runs and an installer upgrade.")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
