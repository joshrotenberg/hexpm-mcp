# AGENTS.md

Working instructions for coding agents, and a quick reference for people.

## Project

hexpm-mcp is an MCP server for querying hex.pm and hexdocs.pm. Deployed on
Fly.io, published to Hex as `hexpm_mcp`, and shipped as standalone binaries
packed by tinfoil. The current version is in `.release-please-manifest.json`.

Built with snodo in Elixir. The Rust/tower-mcp version is archived on the
`master` branch; `main` is the default branch.

snodo is published on Hex (`snodo` and `snodo_jsv`) and resolved through the
`snodo_dep/3` helper in mix.exs. Setting `SNODO_PATH` points both packages at
one local checkout. The MCP layer moved from anubis_mcp to snodo in #81.

## Setup

Elixir 1.18+ on OTP 27+ (CI: 1.18/27 and 1.20/29). `mix deps.get`.
`SNODO_PATH` and `CHEER_PATH` point those deps at local checkouts.

## Gates

Run before every push. CI runs the same commands.

    mix quality          # audit, format, compile -Werror, credo --strict, tests
    mix quality.types    # Dialyzer
    mix docs --warnings-as-errors

Workflow changes also pass actionlint and zizmor (`workflow-lint.yml`). Pin
actions by full commit SHA with a `# vX` comment.

## Conventions

- Conventional Commits for commits and PR titles (release-please reads them).
- No AI attribution lines in commits or PRs.
- Public functions get `@doc` and `@spec`.
- A tool change updates `test/fixtures/mcp_tool_catalog.json` and the skill
  in `priv/plugin/hexpm` when it names the tool.

## Releasing

Merge the release-please PR. CI publishes to Hex, builds and publishes the
binaries (`release.yml`), and deploys to Fly (`deploy.yml`). Details under
Deployment and Release packaging below.

## Layout

```
lib/
  hexpm_mcp.ex             -- Public API (25 functions returning structured maps)
  hexpm_mcp/
    application.ex         -- OTP app: resolves CLI config, starts cache + transport,
                              or runs init and halts
    client.ex              -- HTTP client for hex.pm API (Req)
    hexdocs.ex             -- HexDocs client: sidebar_items parsing, HTML-to-markdown
    osv.ex                 -- OSV.dev client for vulnerability auditing
    toolbox.ex             -- Elixir Toolbox client: curated discovery (groups, trending, search)
    cache.ex               -- ETS-based response cache with TTL + sweeper
    types.ex               -- Response structs (Package, Release, Owner)
    formatter.ex           -- Markdown formatting (one function per API call)
    cli.ex                 -- Cheer command tree; argv -> server config or init;
                              HEXPM_MCP_TRANSPORT when --transport is absent
    cli/init.ex            -- the init subcommand's options
    init.ex                -- hexpm_mcp init: writes the local marketplace and
                              registers it through the claude and codex CLIs

    mcp/
      server.ex            -- Snodo.Server definition (24 tools, 5 resources, 6 prompts)
      stdio_lifecycle.ex   -- stdio task: runs Snodo.Transport.Stdio.serve/2,
                              halts 0 at EOF and 1 on transport failure
      package_completion.ex -- package-name completion for resource and prompt
                              arguments (one cached hex.pm search page)

    mcp/tools/             -- Thin wrappers: call HexpmMcp API -> Formatter -> Snodo.Result
      search.ex, info.ex, versions.ex, release.ex, features.ex,
      dependencies.ex, downloads.ex, owners.ex, readme.ex,
      compare.ex, health.ex, audit.ex, alternatives.ex, dep_tree.ex,
      docs.ex, doc_item.ex, search_docs.ex,
      audit_mix_deps.ex, upgrade_check.ex,
      toolbox_groups.ex, toolbox_group.ex, toolbox_category.ex,
      toolbox_trending.ex, toolbox_search.ex

    mcp/resources/         -- URI resources: hex://{name}/info, /readme, /docs;
                              toolbox://groups, toolbox://{group}/{category}
    mcp/prompts/           -- Guided analysis prompts (6): analyze_package,
                              compare_packages, evaluate_dependencies,
                              recommend_packages, migration_guide, package_review

priv/plugin/hexpm/         -- Claude Code and Codex plugin, embedded by init.ex
  .claude-plugin/plugin.json, .codex-plugin/plugin.json -- no version; init adds it
  skills/hexpm/SKILL.md    -- dependency workflow skill
  hooks/hooks.json, hooks/mix-deps.sh -- PostToolUse hook on mix.exs / mix.lock edits

test/
  test_helper.exs
  hexpm_mcp_test.exs       -- API-level tests (Bypass mocks)
  hexpm_mcp/
    client_test.exs        -- Client HTTP tests (Bypass)
    cache_test.exs         -- Cache TTL/fetch tests
    cli_test.exs           -- argv parsing and config/1
    formatter_test.exs     -- Markdown formatter tests
    hexdocs_test.exs       -- HTML-to-markdown tests
    init_test.exs          -- init planning, written files, host steps (fake runner)
    plugin_test.exs        -- manifests, skill names only served tools, hook script
    toolbox_test.exs       -- Elixir Toolbox client tests (Bypass)
    mcp/
      server_test.exs                 -- discovery, catalogs, argument validation,
                                         HTTP listener per protocol version
      application_acceptance_test.exs -- tools and resources over direct, stdio, and HTTP
      discovery_workflow_test.exs     -- completions, list caching and cursors,
                                         package_review elicitation
      stdio_lifecycle_test.exs        -- the real app over stdio: EOF, drain,
                                         initialize-era negotiation, failure exits
  fixtures/
    mcp_tool_catalog.json  -- expected tools/list catalog (server_test.exs)
  support/
    fixtures.ex            -- Shared test data builders
```

## Design

### Layered architecture

```
iex / Elixir code              MCP clients
       |                            |
  HexpmMcp (public API)       MCP Tools (thin wrappers)
  returns {:ok, map}                |
       |                       HexpmMcp API -> Formatter -> Snodo.Result.text()
  Client / HexDocs / OSV / Toolbox
```

- HexpmMcp: 25 public functions (24 documented + one @doc false helper), usable from iex
- Tools: each is a `Snodo.Tool.Simple` with one `call/2` that calls the API,
  formats, and returns `Snodo.Result.text/1` or `Snodo.Result.error/1`
- Formatter: one format function per API call, takes structured data -> markdown

The snodo runtime is an immutable value, not a process. `Server.runtime/0` is an
ordinary function call that builds it, and the transport child receives it at
startup. `HexpmMcp.Application` starts `HexpmMcp.Cache` plus one transport:

- stdio: `HexpmMcp.MCP.StdioLifecycle`, a temporary task. EOF waits for admitted
  requests, then halts 0; a transport failure prints to stderr and halts 1. A
  consumed stdin cannot be reconnected, so the task is never restarted.
- http: `Snodo.Transport.StreamableHTTP.Server`, snodo's native HTTP/1.1
  listener. It binds `0.0.0.0` on the configured port, serves `/mcp`, and
  checks `Origin` against `allowed_origin_hosts`. Since snodo 0.4.3 it keeps
  connections alive between requests, so the raw-socket helpers in
  `server_test.exs` and `application_acceptance_test.exs`, which read until the
  socket closes, send `Connection: close`.
- none: the test env sets `transport: :none`, so no transport starts and the
  test runner's argv is never parsed as ours.

The server declares three protocol dialects: `Snodo.Protocol.V2026_07_28`,
`V2025_11_25`, and `V2025_06_18`. 2026-07-28 clients use `server/discover`; the
two older versions negotiate through `initialize`. Catalogs use
`pagination: [page_size: 100]` so every list fits on one page, because some
clients (Codex 0.157.1 among them) read only the first page of `tools/list`.
Discovery and the tool, prompt, and resource lists carry 60-second public cache
hints.

Resources declare a `uri_template` (or a fixed `uri` for `toolbox://groups`);
snodo matches the URI and binds its variables before `read/2` runs. Resource
payloads pass through `Snodo.JSONValue.encodable!/1`, which converts atom keys,
structs, and dates into JSON values.

The server installs `Snodo.Schema.Validator.JSV` from `snodo_jsv`. snodo's
default, `Snodo.Schema.Validator.Passthrough`, advertises input schemas but does
not enforce them. With JSV, a `tools/call` with a missing or mistyped argument
returns an `isError` tool result before the handler runs.

The server sends `instructions` (the `@instructions` heredoc in `server.ex`) in
the initialize result and in `server/discover`. A client that defers loading
tool definitions, such as Claude Code with tool search, shows this text in place
of the tool list, so it names the entry tools for each task. It sits in the
client's context for the whole session, so keep it short. Nothing checks the
tool names in it against the catalog.

Completion: the `package_info` resource and the `analyze_package` and
`package_review` prompts complete `name` through `HexpmMcp.MCP.PackageCompletion`.
It fetches one cached hex.pm search page for a `[a-z0-9_]` prefix of 2 to 64
bytes, keeps names that start with the prefix (at most 100), and sets `has_more`
when the upstream page was full.

`package_review` asks for a missing `focus` (quality, security, or upgrade)
through an MRTR form elicitation. A client that cannot answer one, which
includes every 2025-11-25 and 2025-06-18 client, gets a review across all three
focuses unless it passes the `focus` argument.

### HexDocs browsing

HexDocs has no structured API. The approach:
1. Parse `sidebar_items-{hash}.js` (the JS search index) for module listings
2. Fall back to scraping the HTML sidebar if JS unavailable
3. For individual module docs, fetch HTML and convert to markdown (Floki)
4. Strip navigation chrome, extract code language from class attributes
5. Cache aggressively in ETS (docs change only on new releases)

### hex.pm API coverage

We cover every read endpoint in the hex.pm API spec:
- `GET /packages?search=...` -- search
- `GET /packages/{name}` -- info, versions, downloads
- `GET /packages/{name}/releases/{version}` -- release, dependencies, features
- `GET /packages/{name}/owners` -- owners

Note: hex.pm has no reverse_dependencies endpoint (removed in previous version).

## Deployment

Deployed at https://hexpm-mcp.fly.dev/mcp

`fly.toml`: app `hexpm-mcp`, region `sjc`, internal port 8765, `force_https`,
machines auto-stop and auto-start with `min_machines_running = 0`, one
`shared-cpu-1x` VM with 512 MB. The image is built from the Dockerfile with a
plain `mix release` and started with `bin/hexpm_mcp start`, so the transport
defaults to http.

Runtime env, read by `config/runtime.exs` in prod only:
- `HEXPM_MCP_PORT` (default 8765; `--port` overrides it)
- `HEXPM_MCP_CACHE_TTL` (seconds, default 300)
- `HEXPM_MCP_DOCS_CACHE_TTL` (seconds, default 3600)
- `HEXPM_MCP_ALLOWED_ORIGIN_HOSTS` (comma-separated, default
  `127.0.0.1,localhost,::1,hexpm-mcp.fly.dev`)

`fly.toml` sets the first three.

CI/CD pipeline:
1. Push or PR to main -> CI (`ci.yml`): `mix quality` on Elixir 1.18/OTP 27
   and 1.20/OTP 29, `mix quality.types` (Dialyzer), and docs plus `hex.build`
2. Push to main -> release-please creates/updates the release PR
3. Merge release PR -> Release Please creates the tag and a draft GitHub release.
   `release-please.yml` runs `publish-hex` (`mix hex.publish`), `binaries`
   (`release.yml`), and `deploy` (`deploy.yml`).
4. Deploy verification: MCP protocol check against the deployed URL. A
   2026-07-28 `server/discover` must list `2026-07-28` in `supportedVersions`,
   then a `tools/call` of `search` must return a result. Up to 3 attempts.

`deploy.yml` is a reusable workflow (`workflow_call` + `workflow_dispatch`) holding
the single copy of deploy + verify. The release path (`release-please.yml`) calls it
via `uses:`. The deploy job declares `environment: production`, so each deploy is
recorded under the repo Deployments/Environments view. It runs only in
`joshrotenberg/hexpm-mcp` and needs the `FLY_API_TOKEN` secret; `publish-hex`
needs `HEX_API_KEY`.

Manual deploy: `gh workflow run deploy.yml` (workflow_dispatch; the `url` input
overrides the verification URL)

## Release packaging

`.github/workflows/release.yml` builds native Mix releases for macOS arm64
and x86-64, Linux arm64 and x86-64, and Windows x86-64. Set
`TINFOIL_RELEASE_TAR=1` to have Mix emit its release tarball. Rust Tinfoil
packs that tarball into the executable. On Linux the build uses Alpine and
bundles the musl loader and native libraries. The artifact probes exercise
both Alpine and Ubuntu.

The archive filenames match the installer scripts, which verify the shared
`checksums-sha256.txt` manifest. The verification jobs check both default and
explicit stdio, a live Hex lookup, and an installer dry run with and without
`--binary`. A manual run defaults to Actions artifacts. Release Please passes
`publish: true` with an existing release tag. The publish job uploads five
archives and the checksum manifest to the draft, then compares the GitHub asset
states and SHA-256 digests against the verified files. The previous release
remains latest until that comparison passes. A retry can replace partial draft
uploads. A completed older draft is published without taking over latest.

Run the macOS 14 installer check from an Apple Silicon Mac with Tart and
`gh` authenticated as a repository admin. After the workflow is on main,
run `bash scripts/run_sonoma_upgrade_ci.sh v0.3.13` to upgrade from that
release to GitHub's current latest. Pass a second tag to test a specific
published destination. The command starts a disposable Sonoma VM, sends
one job to it in GitHub Actions, and removes the runner and VM afterward.
Keep the cached Sonoma image to avoid downloading it again. By default it
is stored in `~/Library/Caches/hexpm-mcp/sonoma-tart`.

The launcher provides `TINFOIL_BIN_PATH` for standalone defaults and for
`init`. An ordinary Mix release uses the HTTP default for Fly.

## Plugin and init

`priv/plugin/hexpm` is one plugin directory serving both Claude Code and Codex,
in timon's layout. `hexpm_mcp init` (`HexpmMcp.Init`) installs it, modeled on
`due init` and `canale init`: it writes a local marketplace and registers it
through each host's own CLI. It never edits a host's configuration files.

- The tree is embedded at compile time: `@external_resource` per file, and
  `__mix_recompile__?/0` compares the file listing so an added or removed file
  recompiles too. The binary does not depend on how a release copies the
  dot-directories in `priv/`.
- The committed manifests carry no `version`. init writes the application
  version into both installed manifests and the Claude marketplace entry.
- The skill names tools in backticks, and `plugin_test.exs` fails if one is not
  served. It tells agents that `audit_mix_deps` counts advisories for every
  version; drop that caveat when #98 is fixed.
- The hook is `sh` and `grep` only, and prints nothing for files other than
  `mix.exs` and `mix.lock`.

What init does, in order:

1. Plan. Install dir: `--install-dir`, else `$XDG_DATA_HOME/hexpm_mcp` (ignored
   when relative), else `~/.local/share/hexpm_mcp`. A non-empty directory
   without `.hexpm-mcp-install.json` is refused. Binary: `--binary`, else
   `TINFOIL_BIN_PATH`, which points to the outer executable. Under Mix, pass
   `--binary`. Hosts: `--host both` (the default) takes whichever
   of `claude` and `codex` is on PATH; a host named with `--host` must exist.
2. `--dry-run` stops here: nothing written, no host process started.
3. Write the marker first, then the plugin tree (cleared first, so files a newer
   release drops go too), `plugins/hexpm/.mcp.json` pointing at
   `<dir>/bin/hexpm_mcp --transport stdio`, and both marketplace files. The
   binary is copied through a temp file and rename, so a running server keeps
   its inode.
4. Register:

   | Host | Steps |
   |---|---|
   | claude | `plugin marketplace list --json`; `plugin marketplace add <dir> --scope user` unless registered there, otherwise `plugin marketplace update hexpm-local`; `plugin list --json`; `plugin install hexpm@hexpm-local --scope user`, or `plugin update` when installed |
   | codex | `plugin marketplace list --json`; `plugin marketplace add <dir>` unless registered; `plugin add hexpm@hexpm-local` |

   A `hexpm-local` marketplace registered at another path stops the run, as
   does the first failing step. Earlier steps stay applied.
5. Report MCP servers that look like a hand-configured hexpm entry, from
   `claude mcp list` and `codex mcp list --json`. Report only.

### Gotchas

- **The root command sets `args_conflicts_with_subcommands(true)`.** Cheer
  prints help when a command with subcommands gets none, which would stop
  `hexpm_mcp --transport stdio` from serving.
- **`claude mcp list` has no JSON form and health-checks every server**, about
  5s on this host, so init calls it once, after installing. It prints indented
  warnings under a server defined at more than one scope (`├ Server "hexpm" is
  defined in multiple scopes ...`). The parser takes a name of word characters,
  dots, `@`, dashes and spaces only, so those lines and `plugin:<p>:<s>` entries
  never match.
- **Codex lists a plugin's MCP server under its plain name** (`hexpm`) in
  `codex mcp list`, so the duplicate report drops entries whose target is the
  installed binary.
- **Claude Code keeps an uninstalled plugin's cache** in
  `~/.claude/plugins/cache/hexpm-local`, marked `.orphaned_at`, and removes it
  later on its own.
- **Testing init live.** From a checkout, run init against a released binary:
  `mix run -- init --dry-run --binary /path/to/hexpm_mcp`. A run without
  `--dry-run` changes the user's Claude Code and Codex configuration. Remove it
  with `claude plugin uninstall hexpm@hexpm-local --scope user`,
  `claude plugin marketplace remove hexpm-local`,
  `codex plugin remove hexpm@hexpm-local` and
  `codex plugin marketplace remove hexpm-local`.

## Dependencies

- `snodo` ~> 0.4.3 (Hex, via `snodo_dep/3`) -- MCP server framework. Held to
  one minor version because snodo minors carry breaking changes before 1.0.
- `snodo_jsv` ~> 0.4.3 (Hex, via `snodo_dep/3`, optional) -- JSV-backed JSON
  Schema validation for tool arguments
- `req` ~> 0.6 -- HTTP client
- `floki` ~> 0.37 -- HTML parsing
- `jason` ~> 1.4 -- JSON
- `cheer` ~> 0.2.1 -- CLI framework (argv parsing, help, version)
- `bypass` + `excoveralls` -- test only
- `credo` + `dialyxir` + `ex_doc` -- dev/test tooling

Local checkouts: `SNODO_PATH` (snodo and snodo_jsv) and `CHEER_PATH` replace the
Hex requirement with a path dependency.

## Reference

- hex.pm API spec: https://github.com/hexpm/specifications
- snodo: https://hex.pm/packages/snodo, source https://github.com/joshrotenberg/snodo
- OSV.dev API: https://osv.dev/docs/
- Elixir Toolbox API: https://elixir-toolbox.dev/api (OpenAPI: /api/openapi)
- cratesio-mcp (Rust sibling): ~/Code/github.com/joshrotenberg/cratesio-mcp
