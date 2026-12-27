# Home Assistant Assist

The native community integration
[`timmo001/ha-integration-opencode`](https://github.com/timmo001/ha-integration-opencode)
adds an OpenCode conversation agent and AI task to Home Assistant. Assist,
including voice satellites, can then use any model configured in OpenCode,
including OpenCode Go models, while Home Assistant supplies its own device
tools as `homeassistant_*`.

This repository prepares the restricted `assist` agent and documents the
OpenCode server side. Home Assistant and its config remain managed there.

Requirements:

- Home Assistant 2026.10 or newer
- Home Assistant can reach an OpenCode 2 server
- OpenCode 2.3.2 or newer for Home Assistant's tools
- The integration is experimental and may introduce breaking changes

## Repository config

`ai/config/setup-ai-opencode.conf` defines the `assist` agent in
`OPENCODE_CONFIG_AGENTS_ASSIST`. It is included in
`OPENCODE_CONFIG_AGENTS_NAMES` and selected by default in
`OPENCODE_CONFIG_AGENTS_DEFAULT`.

The agent is `mode: primary`, so Home Assistant lists it as a selectable
agent. Its permission rules start with a deny-all baseline and then allow only:

- `homeassistant_*` - Home Assistant's tools from the integration
- `webfetch` - read a URL
- `websearch` - web search, when configured in OpenCode

OpenCode applies the last matching rule, so the explicit allows win over the
deny-all baseline. Everything else, including shell, file reading/editing,
skills, subagents, and other MCP tools, stays denied. This matters because
nobody can approve a permission prompt from a voice satellite; an `ask` rule
is refused like a deny. Home Assistant also allows `homeassistant_*` and
denies the `question` tool for its sessions.

Apply the repository config and restart the OpenCode service:

```sh
bash setup-ai -soc
opencode service restart
```

`setup-ai -soc` backs up an existing `~/.config/opencode/opencode.jsonc` and
merges the selected agents, so keep `assist` selected in the agent picker. To
remove web access from Assist, delete the `webfetch` and `websearch` allow
rules from the agent in `ai/config/setup-ai-opencode.conf` and re-run
`setup-ai -soc`.

Never use OpenCode's `build` agent for Assist. It can run shell commands and
edit files, and with Home Assistant tools enabled it can reach Home
Assistant's administrator API. Use `assist` for every conversation agent that
answers Assist.

## Prepare the OpenCode server

Home Assistant needs to reach the OpenCode server over the network. Bind it
to the private LAN address rather than all interfaces, then confirm the port:

```sh
opencode service set hostname <private-lan-ip>
opencode service restart
opencode service status
```

`setup-ai -soc` also offers these bind options under "Choose OpenCode Web
access". Use the loopback option only if Home Assistant runs on this same
host. Do not use `0.0.0.0` or OpenTunnel remote access for Assist when a
private LAN binding works; keep the server on the home network only.

The default port is `49374` (or the address shown by `opencode service
status`). Allow that TCP port from the Home Assistant host only, for example
in the host firewall. Do not open it to the internet.

The pairing link from `opencode pair` grants access to the full OpenCode
account on this host, not just Assist, so treat it as a secret. Home
Assistant stores the token and renews it weekly; pairing links are one-time
and expire in 5 minutes. If the server password changes, pair again from
Home Assistant.

Create a dedicated working directory for Assist sessions, for example:

```sh
mkdir -p ~/assist
```

Home Assistant lists its `homeassistant_*` tools in every session in the
agent's Directory on the OpenCode server, although only sessions started by
Home Assistant can call them. Pointing the assistant at an unused directory
keeps those tools out of your normal OpenCode sessions. Use the absolute path
(for example `/home/ai/assist`), not `~`, in Home Assistant.

## Install and pair in Home Assistant

On Home Assistant:

1. Open **Settings** > **Devices & services**, or install from the Home
   Assistant Marketplace by searching for **OpenCode**
   (`timmo001/ha-integration-opencode`). For a manual install, copy
   `custom_components/opencode` from the integration repository into
   `config/custom_components/opencode`, then restart Home Assistant.
2. Select **Add integration** and choose **OpenCode**.
3. On the OpenCode host run `opencode pair` and copy one of the printed links
   (`http://<lan-ip>:49374/auth/connect/...`). Paste it into Home Assistant
   within 5 minutes.
4. Pick the model that answers, or clear it to use the agent's own default.
   The integration creates a conversation agent named
   `<model> (<server>)` and an AI task named `<model> AI task (<server>)`.
5. On the Home Assistant OS OpenCode app, the integration finds and pairs the
   app automatically, and the server is named `app`. This repository targets
   an OpenCode server on another machine, where the pairing link is required.

To use an OpenCode Go model, connect the OpenCode Go subscription in
OpenCode and confirm the model is available on this server:

```sh
opencode models | grep '^opencode-go/'
```

Then pick that model in Home Assistant's integration or agent settings. The
OpenCode background service does not inherit shell exports; provider
credentials that a model needs must be available to the service before it can
serve requests. `setup-ai -sll` stores the llama.cpp key in the OpenCode service
environment; for an existing setup or a rotated key, see
[`LLAMACPP.md`](LLAMACPP.md#authentication) and restart the service. A shell
export alone does not reach an already running service.

## Configure the conversation agent

Open the OpenCode integration entry and use **Reconfigure** on its
conversation agent (or add another conversation agent):

- **Agent** - `assist` (the list comes from the server's `/api/agent`; type
  `assist` if an older server does not show it until restarted)
- **Model** - an OpenCode Go model, a local model, or empty for the agent's
  default
- **Directory** - the absolute path created above, such as `/home/ai/assist`
- **Control Home Assistant** - keep **Device control** (the Assist API)
  enabled; the **Home Assistant** API is administrator-only and unavailable
  from voice satellites
- **Instructions** - leave the Home Assistant default unless you need a
  local change; the integration already sends spoken-answer and
  `homeassistant_*` tool instructions per turn
- **Timeout** - default 60 seconds; on a voice satellite a slower answer is
  handed off for up to 10 minutes and announced when finished

Save the subentry. Home Assistant exposes its tools to OpenCode over the
integration's own connection; do not set up the Home Assistant Model Context
Protocol Server integration for this. That separate integration is only for
letting your own OpenCode sessions control Home Assistant.

Then open **Settings** > **Voice assistants** and select the OpenCode
conversation agent for your assistant. Expose only the entities Assist should
see. Test typed Assist first, then a voice satellite.

## Troubleshooting

- **Home Assistant cannot connect** - check `opencode service status`, that
  the server bound a reachable LAN address, that TCP port 49374 is allowed
  from the Home Assistant host, and that the pairing link was used within 5
  minutes.
- **Agent does not appear in the picker** - re-run `setup-ai -soc` with
  `assist` selected, run `opencode service restart`, and check
  `opencode debug agents` lists `assist` with `mode: primary`.
- **Model errors** - verify the model is listed by `opencode models` on the
  OpenCode host and that the OpenCode service has any required provider
  credentials. Provider errors surface in the integration's debug log and the
  Assist conversation.
- **Permission refused** - expected behavior from a speaker. Inspect the tool
  or rule the agent tried to use and add only the specific allow rule needed;
  do not grant `build`-style shell or edit access to an Assist agent.
- **Assistant does not use Home Assistant tools** - confirm the agent has
  **Device control** enabled, the Directory matches the folder on the OpenCode
  server, and the entities are exposed to Assist.
