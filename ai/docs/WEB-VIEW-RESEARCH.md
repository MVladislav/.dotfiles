# Browser views for OpenCode, llama.cpp and Magnitude

Research for optional browser views in `setup-ai`. Versions in the repository's
`setup-versions.conf` are OpenCode `v2.5.1`, llama.cpp `v1.1.1`, and Magnitude
`0.3.52`.

## What each service provides

| Service            | Browser view                                                                                                            | Setup/access mode                                                                                                                                                                                                                                                   | Remote-access notes                                                                                                                                                                                                                              |
| ------------------ | ----------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| OpenCode           | Web UI lists and manages OpenCode sessions.                                                                             | The pinned `v2.5.1` CLI has `opencode pair`, `opencode service`, and foreground `opencode serve`. `opencode pair` starts/uses the managed background server and prints one-time browser pairing links. Local server defaults to loopback and is password-protected. | `opencode pair --remote` uses OpenTunnel and explicitly asks before enabling internet access. SSH forwarding is also supported.                                                                                                                  |
| llama.cpp          | Built-in Llama Chat for chatting with the configured model; it is not an OpenCode-session dashboard.                    | `llama-server` serves it at `/` on the same host/port as its API. `--ui` enables and `--no-ui` disables it. The repo currently defaults `LLAMACPP_UI=0`; `setup-ai -sll` can opt in.                                                                                | Same host/bind/API key as the server. Keep the repo's loopback default unless deliberately choosing a trusted interface; the API key is enabled by default in the repo config.                                                                   |
| Magnitude CLI-only | Built-in browser app for model management, chat, usage, and agent connections; it is not an OpenCode-session dashboard. | `magnitude serve` serves the local app at `http://127.0.0.1:10100/`; `magnitude app open` opens it in a browser. The app is part of `serve`, not a separate switch to enable.                                                                                       | Native network access is off by default. Remote app access requires network access, a chosen bind, an API key, and `network.remoteApp=true`; use a trusted private network or SSH tunnel because network HTTP is plain unless TLS is configured. |

## Llama Chat capabilities and limits

In the pinned llama.cpp release, `--ui-agent` enables browser-side tools and
browser-side MCP without server-side tools. `--tools` and
`--mcp-servers-config` / `--mcp-servers-json` can give the model server-side
filesystem, shell, or MCP capabilities. Those child processes run with the
server's privileges. They are intentionally not enabled by the `setup-ai`
browser-view prompt.

The pinned `v1.1.1` server README documents the built-in UI. This setup does not
add a separate third-party frontend or an external `llama-chat` package.

## Choices implemented by setup

- OpenCode: fzf offers skip, local pairing, or remote pairing. Remote pairing
  still goes through OpenCode's own explicit consent prompt.
- llama.cpp: fzf offers API-only or the built-in Llama Chat UI. It does not
  enable host tools or MCP.
- Magnitude: the local app is available whenever the CLI-only service runs. fzf
  can keep the current network settings or enable the remote app on one selected
  private IPv4 address with a mode-600 API-key config; it also asks whether to
  open the local app in a browser now. No firewall rules are changed. Setup
  copies the unit as `magnitude-serve.service`: Magnitude `0.3.52` reserves the
  canonical `magnitude.service` path for its legacy-startup migration.

Remote binding is never enabled implicitly. Magnitude's remote app uses plain
HTTP unless the user configures TLS; the fzf choice warns about using only a
trusted LAN or VPN. Its SSH-tunnel path remains available without changing
Magnitude network settings. llama.cpp continues to use its existing bind picker
and API-key controls.

OpenCode's rolling documentation also describes `opencode web`; that subcommand
is not present in the pinned `v2.5.1` CLI source, so setup uses the version-tested
`pair` / `service` commands instead.

## First-party sources

- OpenCode Web: <https://opencode.ai/docs/web>
- OpenCode CLI commands: <https://opencode.ai/docs/cli/commands/>
- OpenCode `v2.5.1` service implementation:
  <https://github.com/anomalyco/opencode/blob/v2.5.1/packages/cli-rs/crates/cli/src/commands/service.rs>
- OpenCode `v2.5.1` pairing implementation:
  <https://github.com/anomalyco/opencode/blob/v2.5.1/packages/cli-rs/crates/cli/src/commands/pair.rs>
- llama.cpp `v1.1.1` server documentation:
  <https://github.com/ggml-org/llama.cpp/blob/v1.1.1/tools/server/README.md>
- Magnitude CLI-only installation and serving:
  <https://docs.magnitude.dev/installation/cli-only>
- Magnitude model recommendations and CLI commands:
  <https://docs.magnitude.dev/models>
- Magnitude OpenCode integration:
  <https://docs.magnitude.dev/integrations/opencode>
- Magnitude remote browser access:
  <https://docs.magnitude.dev/api/network-access>
- Magnitude network configuration:
  <https://docs.magnitude.dev/reference/configuration-file>
