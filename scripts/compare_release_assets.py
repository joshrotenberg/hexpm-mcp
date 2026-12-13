"""Compare the two release archives on a clean Unix runner."""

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


def compare_asset(assets, root, label, expected_names):
    suffix = "*.zip" if sys.platform == "win32" else "*.tar.gz"
    archive, = assets.glob(suffix)
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    check(archive.with_name(archive.name + ".sha256").read_text().split() == [digest, archive.name],
          f"{archive.name} checksum mismatch")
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

    codex = "/usr/bin/true"
    if sys.platform == "win32":
        system = Path(os.environ["SystemRoot"])
        env.update(SystemRoot=str(system), PATH=str(system / "System32"),
                   USERPROFILE=str(home), LOCALAPPDATA=str(home / "AppData" / "Local"))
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
    return version, tools


def main(inputs):
    fixture = json.loads(Path("test/fixtures/mcp_tool_catalog.json").read_text())
    names = sorted(tool["name"] for tool in fixture)
    print("## Release packaging comparison\n")
    print("| Packager | Executable bytes | Archive bytes | No-argument launch | Installer dry run |")
    print("| --- | ---: | ---: | --- | --- |")
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp).resolve()
        burrito = compare_asset(inputs / "burrito", work / "burrito", "Burrito", names)
        tinfoil = compare_asset(inputs / "tinfoil", work / "tinfoil", "Rust Tinfoil", names)
    check(burrito == tinfoil, "The artifacts returned different MCP versions or tool definitions")
    print(f"\nBoth artifacts ran hexpm-mcp {burrito[0]}, served {len(names)} identical tools over stdio, "
          "completed a live Hex lookup, and accepted an explicit installer dry run.")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
