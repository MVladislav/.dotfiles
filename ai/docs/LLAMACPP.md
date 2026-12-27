# llama.cpp - local OpenAI-compatible server

Configuration lives in three files:

- `ai/config/setup-ai-llamacpp.conf` - the file you normally edit (model catalog + knobs)
- `ai/config/setup-ai-local-inference.conf` - shared paths, ports and provider defaults
- `ai/config/setup-ai-opencode.conf` - the opencode provider, **generated**, do not hand-edit

Runtime artifacts land in `~/.config/llamacpp/` (`llamacpp.env`, `models.ini`) and
are served by `ai/systemd/llamacpp.service`, a systemd **user** unit.

llama.cpp and Magnitude share one Hugging Face model cache:
`$XDG_CACHE_HOME/huggingface/hub` (default `~/.cache/huggingface/hub`) is
llama.cpp's `LLAMA_CACHE` and the `hub` store under Magnitude's
`modelsDirectory` (`$XDG_CACHE_HOME/huggingface`). Setup adopts legacy
`~/.magnitude/models/hub` and `~/.cache/llama.cpp` model trees into that
location, adds the missing `refs/main` pointer Magnitude expects, and configures
both services there, so a model downloaded by one tool is reused by the other
instead of stored twice.

```sh
bash setup-ai -ill        # build + install llama.cpp and the llama downloader (once)
bash setup-ai -sll -soc   # pick + download model, memory profile, wire it into opencode
```

`-ill` builds llama.cpp with OpenSSL/HTTPS support and installs the unified
`llama` binary alongside `llama-server`/`llama-cli`. Re-run `-ill` after
upgrading from an older build whose binaries cannot download from Hugging Face.

The server is API-only by default on `http://127.0.0.1:8080/v1` and is
loopback-only unless `LLAMACPP_HOST` is explicitly changed. `setup-ai -sll`
asks whether to enable the built-in Llama Chat browser UI at
`http://127.0.0.1:8080/`. It uses the same server bind and API key. The prompt
only enables chat UI; it leaves host tools and MCP disabled. The browser UI is
for Llama Chat sessions, not OpenCode sessions.

Both local pickers show download state and can reclaim disk space, and both
download the model you select:

- `-sll` marks catalog entries `installed` or `not downloaded` from the shared
  Hugging Face cache and offers removal of cached repos for models in the
  llama.cpp catalog before the model picker. After selection it offers to
  download the chosen model into the cache with `llama download`. Confirm the
  prompt to install it now; if you skip, the model stays `not downloaded` and
  router mode fetches it on the first request (HTTPS-enabled build required).
  Because the cache is shared, removing a catalog repo also removes those files
  for any other tool using the same repo; it only deletes repositories you
  explicitly select.
- `-smag` marks Magnitude's hardware-tested recommendations as installed and
  offers removal of Magnitude-installed models with `magnitude models rm`
  before choosing a model. Magnitude-managed models are removed through its CLI
  rather than by deleting shared-cache directories directly.

The catalogs are intentionally different: `-sll` uses the curated llama.cpp
catalog in `ai/config/setup-ai-llamacpp.conf`, while `-smag` uses Magnitude's own
hardware-tested recommendations. They do not have to contain the same models.

---

## Where the RAM goes

Inference memory is four things, and only two of them are yours to choose:

```
weights + KV cache + compute buffers + everything else on the box
```

|              | size                                                  | changes with                               |
| ------------ | ----------------------------------------------------- | ------------------------------------------ |
| **weights**  | the GGUF file size                                    | the quantisation you pick - fixed per file |
| **KV cache** | `ctx × layers × kv_heads × head_dim × 2 × bytes/elem` | context window and KV type                 |
| **compute**  | ~1 GiB (`LLAMACPP_COMPUTE_RESERVE_MIB`)               | batch sizes                                |

The weights are a fixed cost once you choose a quant. The KV cache is the only
part that scales with your conversation history - **doubling `ctx` doubles it**.
So the real decision is: _after the weights, how much RAM is left for history?_

KV cache bytes per element, as a share of f16 (from the ggml block sizes):

| KV type | bytes/elem | vs f16 | use when                                             |
| ------- | ---------- | ------ | ---------------------------------------------------- |
| `f16`   | 2.000      | 100%   | you have RAM to spare, want zero loss                |
| `q8_0`  | 1.063      | 53%    | **default** - half the RAM, effectively lossless     |
| `q5_1`  | 0.750      | 38%    | big box, need a very long window                     |
| `q4_0`  | 0.625      | 31%    | only when the extra context is worth the recall risk |

`setup-ai -sll` prints this arithmetic before writing anything:

```
📦 Qwen3.6 35B-A3B MTP MoE [4-bit, 21.11 GiB]
🧠 KV q8_0 @ 65536 ctx = 1.32 GiB | footprint ≈ 23.4 GiB (weights 21.11 GiB + KV + 1 GiB buffers)
```

Worked example on a **32 GiB** box with the 21.11 GiB `UD-Q4_K_M` weights - about
9 GiB left, of which ~1 GiB is compute:

| ctx   | `q8_0`   | `f16`    |
| ----- | -------- | -------- |
| 32 k  | 0.66 GiB | 1.25 GiB |
| 128 k | 2.65 GiB | 5.00 GiB |

128 k context is comfortable here. On a 16 GiB box the same model would not load
at all - which is why the picker flags fit instead of guessing.

---

## The knobs, and what they actually do

### Weights - `LLAMACPP_MODELS`

One catalog line is `(model, quantisation)`:

```
id | display | hf_repo | quant | size_gib | kv_kib | ctx_max | reasoning | tier
```

The **tier** is the 3-bit / 4-bit / 6-bit / 8-bit choice. Lower bits = smaller
and usually faster, with some quality cost. The `id` is the model name your
clients see, so it is stable across quant changes.

`kv_kib` is derived per model from `2 × layers × kv_heads × head_dim × 2 bytes`
and is what makes the context solver correct.

> The `quant` column must match a real filename in the repo. llama.cpp greps for
> `<quant>.` / `<quant>-` and **fails the download** when nothing matches, so a
> typo is a loud error rather than a silent wrong-file fetch.

### DeepSeek defaults by hardware

With `LLAMACPP_MODELS_DEFAULT=auto`, `setup-ai -sll` chooses a model stage from
system RAM and available GPU memory, then steps down if today's host-memory budget
or disk cannot fit the resident weights, default-context KV cache, reserves and
safety floor:

| Total RAM      | Default stage | Q4_K_M weights |
| -------------- | ------------- | -------------- |
| under 12 GiB   | 1.5B          | 1.04 GiB       |
| 12-24 GiB      | 7B            | 4.36 GiB       |
| 24-48 GiB      | 14B           | 8.37 GiB       |
| 48 GiB or more | 32B           | 18.48 GiB      |

Qwen4-35B-A3B Q4_K_M takes priority with at least 96 GiB RAM and either an
AVX/FMA CPU or 8 GiB free VRAM, or with at least 32 GiB RAM plus 16 GiB free VRAM
reported by `llama-server --list-devices`. It downloads
about 30.64 GiB; llama.cpp reports about 20.40 GiB resident with its Engram table
lazy-loaded. The preset keeps `per_layer_token_embd` on CPU. It can use a
7900 XTX plus large system RAM even when some layers spill to host memory. The
installer prefers HIP/ROCm when available and otherwise auto-builds the Vulkan
backend for detected GPUs. Model choice steps down if the live RAM or disk check
says the preferred stage will not fit. Its hybrid attention has a 20 KiB/token
f16 KV cache; the context picker offers up to the native 1M window only when the
host/GPU memory budget allows it. The linear-attention state is a small fixed cost.

Set `LLAMACPP_MODELS_DEFAULT` to one of the catalog IDs to pin a different picker
default. The DeepSeek R1 tool-use Jinja template is copied from the llama.cpp
version pinned by setup and used for the DeepSeek presets. llama.cpp still labels
DeepSeek R1 tool calling experimental, so test actual OpenCode tool use; the
1.5B stage is a constrained local fallback, not a strong coding agent.

On the current 8 GiB J4125 host, setup sees no AVX/FMA and about 4.2 GiB available,
so it preselects the 1.5B model. Expect slow CPU inference. Magnitude has its own
hardware profiler and model recommender; `setup-ai -imag -smag -soc` installs its
CLI, starts its user service, lets you choose a hardware recommendation,
downloads that model, and merges the generated `magnitude` provider into
OpenCode. Like `-sll`, `-smag` stages its provider in
`~/.config/opencode/generated-providers/` for `-soc` to load, so it does not let
Magnitude's connector write a legacy provider directly into OpenCode's config;
running `-smag` alone reports that the provider is staged but not merged yet.
Run `setup-ai -ill -sll -soc` on each target server: model
selection uses that machine's own RAM and `llama-server --list-devices` output,
not this example host's hardware.

### Context window - `LLAMACPP_CTX_CHOICES`, `LLAMACPP_CTX_DEFAULT`

The offered sizes. `ctx_max` per model caps them (a model never gets offered
more context than it supports), and the solver clamps to what RAM allows.

With `LLAMACPP_N_PARALLEL=1` a request gets the whole window. Raising it splits
the shared KV pool: `parallel=2` roughly halves per-request context.

### Prediction - `LLAMACPP_SPEC_TYPE`

Speculative decoding drafts several tokens and verifies them in one batch. It
speeds up **generation**, not prompt processing.

- `ngram-simple` - **default.** Matches n-grams already in this conversation.
  No extra model, no extra RAM. Best for editing code, where you repeat a lot.
- `draft-simple` - a small standalone draft model. Costs RAM. Set
  `LLAMACPP_SPEC_DRAFT` to `owner/repo:Q4_K_M`; use the same family as the
  target or acceptance collapses.
- `draft-mtp` - for `-MTP-` models that carry their own multi-token head.
- `none` - off.

### GPU - `LLAMACPP_NGL`, `LLAMACPP_SPLIT_MODE`, `LLAMACPP_TENSOR_SPLIT`

Ignored on a CPU-only build.

- `LLAMACPP_NGL=auto` offloads as much as fits, `all` offloads everything, or an
  integer keeps that many layers on the GPU. `auto` is usually right; pin it only
  if you want the CPU kept free for other work.
- `LLAMACPP_TENSOR_SPLIT` is only for **more than one** GPU, as fractions, e.g.
  `"0.6,0.4"` for a 16 GB + 8 GB pair. Leave empty to let llama.cpp decide.

### Vision - `LLAMACPP_MMPROJ`

`0` skips the mmproj projector (less RAM and disk, text only). `1` downloads it
when the repo has one and enables image input over the API.

### Auto load / router - `LLAMACPP_ROUTER`

- `0` - classic. Serves exactly the model you picked; switching means re-running
  `-sll`.
- `1` - **router mode** (default). One endpoint serves **every** catalog model,
  loading each on demand and evicting past `LLAMACPP_MODELS_MAX`. The model id in
  `/v1/models` is the INI section name, so a model with several quant tiers is
  exposed as `qwen3.6-35b-a3b-mtp@UD-Q4_K_M` - the client can pick the weight
  tier too, and all of them show up in the opencode model picker.

Because router mode swaps weights in and out, size `LLAMACPP_MODELS_MAX` for your
RAM: each resident model holds its own weights **and** its own KV cache. Keep
`load-on-startup = false` (already set) so nothing loads at boot. Confirm the
download prompt in `-sll` to install the selected model now; other catalog
models stay unloaded and are downloaded on first request (needs the
HTTPS-enabled build).

---

## Operating it

```sh
systemctl --user restart llamacpp        # apply env changes
systemctl --user status llamacpp
journalctl --user -u llamacpp -f
curl http://127.0.0.1:8080/v1/models     # what is actually served
```

### Accessing it from the console

`setup-ai -sll` saves `LLAMACPP_API_KEY` in `~/.profile-secrets`, so new
interactive shells load it automatically. If you need it in the current shell:

```sh
export LLAMACPP_API_KEY=$(grep -vE '^[[:space:]]*(#|$)' ~/.config/llamacpp/api-key | head -n1)
```

# list models and whether each is loaded

curl -s -H "Authorization: Bearer $LLAMACPP_API_KEY" \
 http://127.0.0.1:8080/v1/models | jq -r '.data[] | "\(.id)\t\(.status.value)"'

# chat (the model id is the preset section name, e.g. lfm25-2.6b@Q4_K_M)

curl -s -X POST http://127.0.0.1:8080/v1/chat/completions \
 -H "Authorization: Bearer $LLAMACPP_API_KEY" \
 -H 'Content-Type: application/json' \
 -d '{"model":"lfm25-2.6b@Q4_K_M","messages":[{"role":"user","content":"hello"}]}'

````

Router mode routes by the `model` field, so **GET endpoints need `?model=`**:

```sh
curl -H "Authorization: Bearer $LLAMACPP_API_KEY" \
  'http://127.0.0.1:8080/metrics?model=lfm25-2.6b@Q4_K_M'
````

`/metrics` without it returns `400 model name is missing from the request`, which
is expected, not a failure.

### Reading a response

`llama-server` returns standard OpenAI fields plus two llama.cpp extras worth
knowing:

```jsonc
{
  "choices": [
    {
      "message": {
        "content": "...", // the answer
        "reasoning_content": "...", // thinking trace, when the model emits one
      },
    },
  ],
  "usage": { "completion_tokens": 58 }, // includes reasoning tokens
  "timings": {
    // llama.cpp extra, humans only
    "predicted_per_second": 2.76, // generation rate
    "prompt_per_second": 3.31, // prompt processing rate
  },
}
```

Two things that catch people out:

- **`max_tokens` covers thinking too.** A reasoning model spends the first part
  of its budget on `reasoning_content`. Asking for 30 tokens on `lfm25-2.6b` can
  return an empty `content` with a complete trace beside it. Budget for it, or use
  `--reasoning-budget` / `-rea off` to suppress thinking.
- **`reasoning_content` is per model, not per family.** Verified on this pin:
  `lfm25-2.6b` returns it, `lfm25-1.2b-instruct` does not. llama.cpp enables it
  when the chat template supports it (`-rea auto`). The catalog `reasoning` column
  drives how opencode presents thinking; it does not force a model to think.

Because reasoning is preserved in history by default, it consumes context. With a
small `ctx`, disable it per model in the preset with `reasoning-preserve = false`.

The `timings` block is why `llama-bench` and the API agree, and it is the quickest
way to tell a slow model from a slow machine. On a CPU without AVX/FMA, ggml
falls back to scalar kernels and a few tokens/second is normal - `-sll` reports the
SIMD features it found.

For a terminal chat without the HTTP server at all, `llama-cli` downloads and runs
a model directly - it does not go through the router and does not use the service:

```sh
export LLAMA_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/huggingface/hub"
llama download -hf LiquidAI/LFM2.5-2.6B-GGUF:Q4_K_M --no-mmproj
llama-cli -hf LiquidAI/LFM2.5-2.6B-GGUF:Q4_K_M -c 8192
llama-bench -hf LiquidAI/LFM2.5-2.6B-GGUF:Q4_K_M -p 512
```

`llama download` fetches only the GGUF into the cache without loading it into
RAM; `-sll` uses it for the selected model.

The service sets `LLAMA_CACHE` to that shared hub in `llamacpp.env`; set it in
your shell too if you want manual `llama-cli`/`llama-bench` runs to reuse models
already downloaded there instead of the default `~/.cache/llama.cpp`. Running
`llama-cli` while the service holds the same weights will fight over RAM - stop
the unit first (`systemctl --user stop llamacpp`).

## Listener and access

The server binds only to `127.0.0.1:8080` by default. `setup-ai -sll` does not
prompt for a bind address and does not expose the service to the network; the
local API is enough for OpenCode and other clients on this machine.

For a deliberately shared server, change `LLAMACPP_HOST` in
`ai/config/setup-ai-llamacpp.conf` to a specific address or `0.0.0.0`. This is an
explicit override, not a setup prompt. Keep `LLAMACPP_API_KEY=1`: without a key,
anything routable can spend this host's RAM and GPU and trigger a multi-GB model
download. Setup reports the address scope and warns if a non-loopback bind has
auth disabled. Put it behind a reverse proxy with TLS and source restrictions
for anything beyond a trusted private network; do not expose llama-server
directly to the wider internet.

Local clients (OpenCode, curl verification) connect to `127.0.0.1` for loopback
and wildcard binds, or to the explicit bind address otherwise. Remote clients
use `http://<address>:8080/v1` with the same `Authorization: Bearer` header.

### Authentication

`LLAMACPP_API_KEY=1` (the default) generates a 48-char key on the first
`setup-ai -sll` and stores it at `~/.config/llamacpp/api-key` with mode `600`. That
file is the single source of truth and is never committed; the llama.cpp env
file only references it via `LLAMA_ARG_API_KEY_FILE`, and setup copies it to
`~/.profile-secrets` and the OpenCode service env. Rotate by deleting the file
and re-running `setup-ai -sll`, which refreshes both copies.

`/health` stays public by design (that is what health checks are for);
everything else returns `401` without the header.

opencode is wired to the same key through the config in
`ai/config/setup-ai-opencode.conf`, which references `{env:LLAMACPP_API_KEY}` rather than
embedding the secret. OpenCode resolves that variable in its background service,
not in your interactive shell, so `setup-ai -sll` both saves
`LLAMACPP_API_KEY` in `~/.profile-secrets` and stores it in the OpenCode service
environment with `opencode service set env`. Apply the result with:

```sh
opencode service restart
```

A key saved through `opencode auth login` for `llama.cpp` takes precedence over
the provider's `{env:LLAMACPP_API_KEY}` reference, so `setup-ai -sll` also logs
out any stored `llama.cpp` credentials from OpenCode before telling you to
restart. To inspect or remove one manually:

```sh
opencode auth list --format json | jq '.[] | select(.id == "llama.cpp")'
opencode auth logout llama.cpp <credential-id>
```

Rotating the key (deleting `~/.config/llamacpp/api-key` and re-running
`setup-ai -sll`) updates both places. For an existing setup, store the key and
restart the OpenCode service manually:

```sh
opencode service set env LLAMACPP_API_KEY \
  "$(grep -vE '^[[:space:]]*(#|$)' ~/.config/llamacpp/api-key | head -n1)"
opencode service restart
```

### Reading the logs

After a restart plus a model load you should see **no errors and only two
warnings** (`LLAMA_ARG_HOST` / `LLAMA_ARG_PORT` are set, but will be overwritten by
command line argument). Those two cannot be avoided: the router binds its own
listener from the environment _and_ forwards those flags to each child.

Everything else you may still see, and why:

Router mode probes every preset at startup, and reports the outcome at error level
even when nothing is wrong. Both of these are harmless; neither stops a model
from loading:

- `gguf_init_from_file: failed to open GGUF file '<repo>:<quant>'` - one per
  catalog model that is not downloaded yet. `/v1/models` shows it as `unloaded`
  until a request names it, at which point it downloads (on a build with HTTPS
  support) and loads fine.
- `common_download_get_hf_plan: no GGUF files found in repository <repo>` -
  emitted for models that **are** cached. Confirmed non-fatal: the cached file is
  then used and the model loads normally.

Check `/v1/models` rather than the log to decide whether something is wrong.

- `security: router mode enabled` - true and worth keeping in mind; see
  [Authentication](#authentication) above.
- `server default port will be changed to :9931` - upstream FYI. The port here is
  set explicitly, so it will not move.

GPU options (`--gpu-layers`, `--split-mode`) are only written into the env file
when the build actually has a GPU backend, so a CPU-only build stays quiet.

In router mode the context size, KV type and slot count live in the preset `[*]`
block rather than the env file, because the router passes them to each child as
command line arguments. Setting both makes every child warn about the override.

### OpenCode Web access

`setup-ai -soc` offers explicit OpenCode Web access modes:

- **Skip** - leave the current server state untouched.
- **Local only** - bind `127.0.0.1` (loopback); only this computer can connect.
- **Home private network** - bind a selected RFC1918 private IPv4 address so
  other devices on the same home LAN can connect. Do not select this on public
  or untrusted Wi-Fi.
- **Remote via OpenTunnel** - opens an internet relay and exposes the OpenCode
  server to the internet. This is clearly separated from LAN access and requires
  an explicit `[y/N]` confirmation before pairing.

Local and private-network modes print a one-time password-protected pairing link
and QR code from `opencode pair`. The bind address is persisted with
`opencode service set hostname`; inspect or change it later with
`opencode service get` / `opencode service set hostname <addr>`.

### Hardening notes

- CORS is derived from the bind address: `localhost` for loopback and wildcard
  binds, otherwise the single origin `http://<bind>:<port>`. It only affects
  browsers - curl, opencode and the SDKs never send an `Origin` header. The
  default loopback bind therefore uses `localhost`.
- Set `LLAMACPP_CORS_ORIGINS` to one exact origin if a page served from another
  host must call the API. **One value, not a comma list**: llama.cpp treats
  anything that is not `*` or `localhost` as a single literal header value, so a
  comma-joined list silently blocks every browser.
- The generated `llamacpp.env` and `api-key` are both mode `600`. Neither is ever
  committed - the key is generated on the machine, not stored in the repo.
- `--sleep-idle-seconds` has no `LLAMA_ARG_*` form, so it cannot be set from the
  env file; add it to `ExecStart` in the unit if you want it.
- Check RAM per token yourself with `llama-bench`.
