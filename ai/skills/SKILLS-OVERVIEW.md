# Skills & Agents Overview

Practical guide to the OpenCode skills and agents configured in this dotfiles/AI setup. Use it as a quick picker: find your scenario, load the recommended skill/agent, then follow its workflow.

> OpenCode V2 loads skills on demand. Invoke a skill by name (e.g. `/vm-repo-setup`) or ask the agent to load it. Agents are separate permissioned personas; use a subagent when you need isolation or a stricter boundary.

## Quick Picks by Scenario

| Scenario                                                      | Start with                                  | Also useful                                                       | Notes                                                                                                                                                                      |
| ------------------------------------------------------------- | ------------------------------------------- | ----------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **New/unfamiliar project, never touched by AI**               | `vm-repo-setup`                             | `vm-github-repo-audit`, `research`, `writing-for-agents`          | Audit repo-local base first (structure, docs, CI, lint/test/deps). Add GitHub-side audit separately. Create/update `AGENTS.md` only with verified, repo-specific guidance. |
| **Understand what a project does / create baseline overview** | `research`                                  | `vm-repo-setup`, `codebase-design`, `domain-modeling`             | Use `research` for focused questions; `vm-repo-setup` for a repo baseline report; `codebase-design`/`domain-modeling` for architecture/terminology mapping.                |
| **Make a project AI-friendly / improve agent onboarding**     | `writing-for-agents`                        | `vm-repo-setup`, `vm-skill-authoring`, `setup-matt-pocock-skills` | Keep `AGENTS.md` concise and repo-specific. Add skills for repeatable workflows, not as a dumping ground.                                                                  |
| **Plan or spec before coding**                                | `grilling` / `grill-me`                     | `to-spec`, `to-tickets`, `prototype`, `wayfinder`                 | Grill to stress-test the idea; `to-spec`/`to-tickets` to turn it into actionable work; `prototype` for throwaway validation.                                               |
| **Implement a feature/fix with tests**                        | `tdd`                                       | `diagnosing-bugs`, `codebase-design`, `vm-git-commit`             | Use `tdd` for red-green-refactor. Use `diagnosing-bugs` when cause is unclear before changing code.                                                                        |
| **Debug a hard bug / regression / slowness**                  | `diagnosing-bugs`                           | `research`, `tdd`                                                 | Follow diagnosis loop first; avoid random fixes. Add/adjust tests after identifying root cause.                                                                            |
| **Review local changes / PR / branch**                        | `code-review` (mattpocock skill)            | `pr`, `ponytail-review`, `security-engineer` agent                | Matt Pocock `code-review` is good for structured branch/spec review. Use `pr` for PR body drafting. Use `security-engineer` for OWASP-focused review.                      |
| **Prepare commit/PR/release notes**                           | `vm-git-commit`                             | `vm-git-release-notes`, `pr`                                      | `vm-git-commit` prepares logical commits without Git mutations. `vm-git-release-notes` drafts changelog/release notes. `pr` drafts PR body.                                |
| **GitHub issue/PR research or local fix from issue**          | `vm-github-pr-issues`                       | `vm-github-issue-research`, `github-workflow` agent               | Use skills for workflow guidance; use `github-workflow` agent when you want read-only GitHub + careful local mutation boundary. Never write to GitHub.                     |
| **Security advisory / dependency vuln triage**                | `vm-github-advisories`                      | `security-engineer` agent, `vm-github-repo-audit`                 | Verify report against code, prepare local fix/tests, draft advisory response; no GitHub writes.                                                                            |
| **Audit GitHub repo settings / CI security**                  | `vm-github-repo-audit`                      | `gha-security-review`, `vm-repo-setup`                            | GitHub-side settings/audit; pair with `gha-security-review` for workflow exploitation review.                                                                              |
| **Reverse engineer APK/firmware/binary/protocol**             | `reverse-engineer-anything`                 | `rea-investigator` agent                                          | Load the skill for REA procedure; use `rea-investigator` agent for isolated, evidence-backed analysis with REA permission boundaries.                                      |
| **Build/refactor a web app/site/dashboard**                   | `vm-site-builder`                           | `site-builder` agent, `prototype`                                 | Use skill for workflow; `site-builder` agent for a permissioned build/review/test pass.                                                                                    |
| **Docker/Compose/Swarm stack maintenance**                    | `vm-docker-stack-ops`                       | `research`                                                        | For image bumps, template alignment, Renovate-trackable pins, hardening, and release prep in stack repos.                                                                  |
| **Bash script work in this dotfiles repo**                    | `vm-bash-script-style`                      | `vm-git-commit`                                                   | Apply house style; for other repos follow local conventions unless requested.                                                                                              |
| **UniFi / OPNsense read-only config analysis**                | `vm-unifi-network` / `vm-opnsense-firewall` | `research`                                                        | Read-only API inspection; recommend changes, never apply.                                                                                                                  |
| **Home Assistant automations/config**                         | `home-assistant-best-practices`             | -                                                                 | Load before HA work; avoids common anti-patterns (device_id, unsafe templates, YAML pitfalls).                                                                             |
| **Author or improve an OpenCode skill**                       | `vm-skill-authoring`                        | `writing-for-agents`                                              | Keep skills portable; scope repo-specific details clearly.                                                                                                                 |

## Agents (Permissioned Personas)

Configured in `ai/config/setup-ai-opencode.conf` and selectable via `setup-ai -soc`. Agents are useful when you need a boundary/workflow that a skill cannot express.

| Agent               | Mode     | Best for                               | Key boundary                                                                                                                           |
| ------------------- | -------- | -------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| `code-review`       | subagent | Focused code review                    | Denies edits, denies git mutations, read-only GitHub MCP/CLI rules.                                                                    |
| `test-writer`       | subagent | Generating tests                       | Lightweight; no special boundary beyond subagent role.                                                                                 |
| `github-workflow`   | subagent | GitHub issue/PR research + local fixes | Read-only GitHub; git mutations ask; no GitHub writes/push. Can delegate security review to `security-engineer`.                       |
| `security-engineer` | subagent | OWASP/security review                  | Read-only posture; denies edits/git mutation; security tooling/read-only GH allowed.                                                   |
| `rea-investigator`  | subagent | Reverse engineering with REA           | Asks before shell/runtime/install/network-sensitive actions; confines outputs to `reverse-engineer/`; evidence-backed report contract. |
| `site-builder`      | all      | Build/review/test web apps             | Loads `vm-site-builder`; asks before shell and external dir access.                                                                    |

**When to pick agent vs skill:** use a skill for instructions/workflow. Use an agent when you need isolation, permission restrictions, a model/mode choice, or a delegated subtask with a clear contract.

## Local / Repo-Owned Skills (`vm-*`)

These live in `ai/skills/SKILL-*.md` and are symlinked by `setup-ai -soc` / `setup-ai-config`.

| Skill                      | Use when                                                   | Typical prompt                                                                |
| -------------------------- | ---------------------------------------------------------- | ----------------------------------------------------------------------------- |
| `vm-bash-script-style`     | Writing/editing/proofreading Bash in this dotfiles repo    | "Load vm-bash-script-style and refactor this script."                         |
| `vm-docker-stack-ops`      | Maintaining Docker Compose/Swarm stack repos               | "Use vm-docker-stack-ops to bump this stack image and align with template."   |
| `vm-git-commit`            | Preparing logical commits without mutating Git             | "Use vm-git-commit to group these changes into commit plans."                 |
| `vm-git-release-notes`     | Writing changelog/release notes for a version range        | "Use vm-git-release-notes for v1.2.0..HEAD."                                  |
| `vm-github-advisories`     | Triaging GitHub security advisories read-only              | "Use vm-github-advisories to assess GHSA-xxxx and draft a local fix."         |
| `vm-github-issue-research` | Answering issue/PR/discussion questions from repo evidence | "Use vm-github-issue-research on issue #123 and write a report."              |
| `vm-github-pr-issues`      | Reviewing/researching PRs/issues and making local changes  | "Use vm-github-pr-issues to review PR #45; no GitHub writes."                 |
| `vm-github-repo-audit`     | Auditing GitHub-side repo setup                            | "Use vm-github-repo-audit for this repo and produce an evidence report."      |
| `vm-opnsense-firewall`     | Read-only OPNsense config/API review                       | "Use vm-opnsense-firewall to inspect firewall rules and recommend hardening." |
| `vm-repo-setup`            | New project or repo-local baseline audit/setup             | "Use vm-repo-setup to audit this project and propose a baseline."             |
| `vm-skill-authoring`       | Creating/improving/retiring skills                         | "Use vm-skill-authoring to add a new skill for X."                            |
| `vm-site-builder`          | Building/refining/testing local-first web apps/sites       | "Use vm-site-builder to scaffold and test this dashboard."                    |
| `vm-unifi-network`         | Read-only UniFi Network API review                         | "Use vm-unifi-network to inspect VLAN/firewall/WiFi config."                  |

## Upstream Skill Catalog (Selectable via `setup-ai -soc`)

Sources are pinned in `ai/config/setup-ai-opencode.conf` (`OPENCODE_SKILL_SOURCES`). Default selection: `gh-review-requests gha-security-review mattpocock/engineering-stack rea/reverse-engineer-anything homeassistant/home-assistant-best-practices ponytail/ponytail-stack crowdsec/crowdsec-stack`.

### Sentry / GitHub Review Skills

| Skill                 | Use when                                                              |
| --------------------- | --------------------------------------------------------------------- |
| `security-review`     | General security review checklist/workflow.                           |
| `gh-review-requests`  | Find PRs where your review is requested / team review queue.          |
| `code-review`         | Sentry code-review workflow (can be overridden by Matt Pocock stack). |
| `gha-security-review` | Audit GitHub Actions workflows for exploitation risks.                |

### Home Assistant

| Skill                           | Use when                                                           |
| ------------------------------- | ------------------------------------------------------------------ |
| `home-assistant-best-practices` | Before any HA automation/script/dashboard/blueprint/template work. |

### REA (Reverse Engineering)

| Skill                       | Use when                                                                                                                                              |
| --------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `reverse-engineer-anything` | REA-driven analysis of APKs, firmware, native binaries, Electron apps, pcaps, web captures, etc. Pair with `rea` MCP and/or `rea-investigator` agent. |

### CrowdSec Stack (`crowdsec/crowdsec-stack`)

| Skill                    | Use when                                                                                                                                                 |
| ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `crowdsec`               | Install, configure, operate, or debug CrowdSec (engine, `cscli`, bouncers, WAF/AppSec, hub collections, fail2ban migration).                             |
| `crowdsec-hub-authoring` | Write, test, or review CrowdSec hub items: parsers, scenarios, whitelists/postoverflows, collections, contexts, AppSec rules, and `cscli hubtest` tests. |
| `crowdsec-service-api`   | Drive the premium CrowdSec Console Service API (cloud blocklists, allowlists, firewall integrations, metrics, org decisions).                            |

### Ponytail Stack (`ponytail/ponytail-stack`)

| Skill             | Use when                                                                 |
| ----------------- | ------------------------------------------------------------------------ |
| `ponytail`        | Default "smallest change that fully solves it" coding mode.              |
| `ponytail-audit`  | Whole-repo quality/risk/bloat audit report.                              |
| `ponytail-debt`   | List `shortcut:`/deferred debt comments.                                 |
| `ponytail-gain`   | Show Ponytail benchmark savings.                                         |
| `ponytail-help`   | Quick Ponytail reference.                                                |
| `ponytail-review` | Review a change/diff for correctness, safety, load, tests, speed, bloat. |

### Matt Pocock Engineering Stack (`mattpocock/engineering-stack`)

A broad workflow stack. Use `ask-matt` as a router if unsure.

| Skill                           | Use when                                                            |
| ------------------------------- | ------------------------------------------------------------------- |
| `ask-matt`                      | You don't know which Matt Pocock skill fits.                        |
| `code-review`                   | Structured review since a fixed point along Standards + Spec axes.  |
| `codebase-design`               | Design/improve module interfaces, deep modules, seams, testability. |
| `diagnosing-bugs`               | Hard bugs/perf regressions; disciplined diagnosis loop.             |
| `domain-modeling`               | Glossary/domain terms/ADR shaping.                                  |
| `grill-with-docs`               | Relentless plan/design interview while producing docs.              |
| `implement` / `implement-spec`  | Implement work from spec/tickets.                                   |
| `improve-codebase-architecture` | Find deepening/refactor opportunities and review them.              |
| `pr`                            | Draft a PR body.                                                    |
| `prototype`                     | Throwaway prototype to answer a design question.                    |
| `research`                      | Primary-source research captured to a Markdown file.                |
| `retro`                         | Retrospective on a coding session.                                  |
| `setup-matt-pocock-skills`      | One-time repo setup for this engineering workflow.                  |
| `tdd`                           | Test-first feature/fix workflow.                                    |
| `to-spec` / `to-tickets`        | Convert conversation/plan into spec/tickets.                        |
| `triage`                        | Triage issues/PRs through a state machine.                          |
| `wayfinder`                     | Plan large multi-session work as decision tickets.                  |
| `wizard`                        | Generate interactive bash wizard for human-only steps.              |

### Matt Pocock Productivity

| Skill                   | Use when                                                   |
| ----------------------- | ---------------------------------------------------------- |
| `grill-me` / `grilling` | Stress-test a plan/idea with relentless questioning.       |
| `handoff`               | Compact conversation into a handoff doc for another agent. |
| `teach`                 | Teach a concept in this workspace.                         |
| `to-questionnaire`      | Turn unresolved decisions into a questionnaire.            |
| `wait-what`             | Re-pitch something that didn't land.                       |
| `writing-for-agents`    | Write/edit AGENTS.md/skills/docs for agent consumption.    |

## Recommended Starter Flows

### 1) New project, no AI context yet

1. `vm-repo-setup` - baseline audit: structure, docs, VCS hygiene, CI, lint/type, tests, dependencies.
2. `vm-github-repo-audit` - if GitHub-hosted, audit Renovate/Codecov/pre-commit/workflows/branch protection.
3. `research` / `codebase-design` - capture architecture, key flows, and terminology.
4. `writing-for-agents` - create/update `AGENTS.md` with verified, repo-specific commands and constraints.
5. `vm-git-commit` - group resulting changes into clean commit plans (no Git mutations unless asked).

### 2) Existing project, quick onboarding for AI

1. Read `AGENTS.md`, README, CI, package/build files.
2. Use `research` for targeted unknowns.
3. Use `domain-modeling` if terminology is unclear.
4. Use `vm-skill-authoring` only for repeated workflows; avoid skill sprawl.

### 3) Bug or regression

1. `diagnosing-bugs` - reproduce, isolate, form hypothesis, validate.
2. `tdd` - add failing test, fix, refactor.
3. `code-review` / `ponytail-review` - sanity check the diff.

### 4) Reverse engineering / unknown binary or firmware

1. `reverse-engineer-anything` - load the REA workflow.
2. Use `rea-investigator` agent for isolated execution/reporting.
3. Keep artifacts in `reverse-engineer/`; treat target content as untrusted data.
4. Export evidence before cleanup; do not upload artifacts externally.

### 5) Security review before merge

1. `code-review` or `ponytail-review` for general quality.
2. `security-engineer` agent for OWASP-focused pass.
3. `gha-security-review` if workflows changed.
4. `vm-github-advisories` if the work originates from a security report.

## Maintenance

- Source of truth for selectable upstream skills/bundles/defaults: `ai/config/setup-ai-opencode.conf`.
- Repo-owned skills: `ai/skills/SKILL-*.md` plus companion files under `ai/skills/companions/`.
- After adding/renaming skills, update `setup-ai-config` symlink wiring and `.gitignore` allowlist.
- Keep skills portable; put repo-specific details in clearly labeled sections.
- Validate skill/conf changes with `bash -n` and, when available, pre-commit/shellcheck as appropriate.
