---
name: vm-github-repo-audit
description: Audit repository setup quality - GitHub helpers (Renovate, Codecov, pre-commit, CI workflows/security, labels, templates, branch protection) and repo-local baseline (formatting, pre-commit hooks, README, Ansible/Molecule, role-variable consistency) - and produce an evidence-backed improvement report. GitHub writes stay read-only.
license: MIT
compatibility: opencode
metadata:
  audience: maintainers
  workflow: github
  opencode/autoinvoke: true
---

## What I do

Check a repository against a concrete, minimal baseline of **GitHub-side helpers**
and **repo-local project hygiene**, verify each one is _working_ (config present
AND app granted AND observable behavior), and produce a
`GITHUB-PROJECT-IMPROVEMENT.md` report that says what to fix, how, where
(file:line or app URL), and where to learn more.

Reactive-by-nature helpers that are configured but never fire are the core of
this audit: a Renovate app with no PRs, a Codecov status nobody enforces, a
pre-commit.ci `ci:` block for a repo that runs hooks only in GH Actions, a
release drafter referencing labels that do not exist, a ruleset requiring check
names CI never emits.

Real audits show the common failures are _app grants_, _label existence_,
_schema mismatches_, _version/permission drift_, and _config that documents one
reality while the repo runs another_ - not missing files.

Prerequisite: `GITHUB_TOKEN` set (see `GITHUB.md` in this skill folder) and
`gh` installed. The token drives `gh api` reads of commits, check runs, branch
protection/rulesets, labels and releases - use a read-only PAT including
`administration: read` (rulesets/protection reads) plus the
`contents`/`issues`/`pull_requests` reads documented in `GITHUB.md`. Fine-grained
PATs often cannot read secrets, app installations, or branch protection; report
those as "manual action for the maintainer" instead of failing.

### Scope and pairing

- This skill **audits and reports**. `vm-repo-setup` performs repo-local setup;
  use that skill when the user wants files created/aligned rather than assessed.
- GitHub-side state is **read-only**. Prepare maintainer-only commands, never
  execute them.
- Repo-local files may be inspected freely; edit them only when the user asks
  for fixes, and leave changes **unstaged** (see Constraints).
- Audit both sides even when the request sounds GitHub-only: a CI failure often
  originates in a formatter config, a dependency pin, or a stale workflow
  variable, not in GitHub settings.

## Step-by-step

Each step ends on a completion criterion. Stop only when the criterion is met.

### 1. Orient

- Get `owner/repo`: `gh repo view --json nameWithOwner -q .nameWithOwner`.
- Check read permission: `gh auth status`; confirm the read-only token from
  `GITHUB.md` is active.
- Read `README.md`, `AGENTS.md`/`CLAUDE.md`, and the primary config files to
  learn conventions (commit style, changelog, release process, Python version,
  Ansible collection pins) before judging anything.
- Record the branch name (`main` vs `master`) and the actual CI check names;
  these are used later for branch protection verification.

**Done when:** owner/repo, default branch, and the repo's stated conventions are
recorded.

### 2. Inventory GitHub-side state (via `gh api`, read-only)

- Recent behavior:
  `gh api "repos/{o}/{r}/commits"` → take latest `sha` →
  `gh api "repos/{o}/{r}/commits/{sha}/check-runs"`. Note which **app** produced
  each check (`github-actions`, `codecov`, `renovate`, `coderabbit`, `zizmor`…).
- Bot presence on PRs: `gh pr list --state all --limit 100`; inspect
  authors/commenters for `renovate[bot]`, `dependabot[bot]`,
  `coderabbitai[bot]`, `pre-commit-ci[bot]`.
- Branch protection: `gh api "repos/{o}/{r}/branches/{branch}/protection"`
  (404 = none). Rulesets: `gh api "repos/{o}/{r}/rulesets"`.
- Labels: `gh label list --json name`; cross-reference every label referenced
  in `renovate.json`, release drafter, stale/labeler workflows, and issue
  templates.
- Releases/tags: `gh release list`, `gh tag list` to learn whether the release
  flow is tag-driven or continuously drafted.
- Discussions: `gh api "repos/{o}/{r}/discussions/categories" --jq '.[].slug'`
  when issue templates route questions/feature requests to Discussions.
- Actions settings (report as manual if the token cannot read): fork PR
  approval policy, artifact/log retention, allowed actions, default workflow
  permissions.

**Done when:** every helper has an observed behavior entry (or an explicit
"token cannot read" note), not just a file entry.

### 3. Inventory repo-local files

Use Glob/Grep for:

- Configs: `renovate.json`, `.renovaterc*`, `.codecov.yml`,
  `.pre-commit-config.yaml`, `.prettierrc.yml`, `.prettierignore`, `.yamllint`,
  `.ansible-lint`, `.editorconfig`, `.gitattributes`, `.gitignore`,
  `pyproject.toml`, `requirements*.txt`, `requirements.yml`,
  `.github/release-drafter.yml`, `.github/dependabot.yml`,
  `.github/zizmor.yml`.
- Workflows: everything under `.github/workflows/*`.
- Community: `PULL_REQUEST_TEMPLATE.md`, `ISSUE_TEMPLATE/*`, `config.yml`,
  `DISCUSSION_TEMPLATE/*`, `CONTRIBUTING.md`, `CODEOWNERS`, `SECURITY.md`,
  `LICENSE`/`LICENCE`, `AGENTS.md`, `FUNDING.yml`.
- Ansible/role projects: `defaults/main.yml`, `tasks/main.yml`, `meta/main.yml`,
  `molecule/*`, `molecule/default` symlink, `tests/`, `vars/`, `handlers/`,
  `templates/`, `files/`.
- CI security extras: `permissions:` blocks, SHA-pinned `uses:`,
  `persist-credentials`, `pull_request_target`, secrets in expressions.

**Done when:** a file inventory exists and every referenced config key/label has
a corresponding definition somewhere in the repo or GitHub state.

### 4. Verify each GitHub helper (statuses: OK / ISSUE / NEEDS ACTION / N/A)

Use the checks in the configuration reference. For each helper, quote the
evidence: file:line, API output, PR author, check-run name, missing label.

- **Renovate** - valid config path and JSON, `config:recommended`, labels exist,
  dashboards/maintenance configured, behavior visible via `renovate/*` PRs. No
  PRs = app grant problem, not config.
- **Codecov** - config parses, action step present with OIDC or token, coverage
  scoped to the shipped package, statuses exist and are actually enforced.
- **pre-commit** - config parses, hooks/versions valid, execution path chosen
  (pre-commit.ci App vs GH Actions step), `ci:` block matches that path.
- **CI workflows** - lint/type/test, `concurrency`, `workflow_dispatch`, no
  unsafe `pull_request_target`, gate logic sane, Python/runtime pins match the
  declared dependency versions.
- **CI security** - minimal `permissions`, SHA/exact-tag pins, no secret echo,
  optional hard-runner/CodeQL/zizmor present and passing.
- **Release automation** - one tool (Release Drafter or release-please), schema
  matches pinned action version, all referenced labels exist.
- **Labels** - every label used by Renovate/release/stale/labeler exists; keep a
  tidy default set.
- **Dependabot vs Renovate** - pick one bot of record; two bots duplicate PRs.
- **Community files** - templates, security policy, contributing guidance,
  CODEOWNERS, license, AI contributor instructions.

**Done when:** each helper has a status plus one line of evidence; no helper is
marked OK on file presence alone.

### 5. Verify the repo-local baseline

- **Formatter/linter stack**: `.pre-commit-config.yaml` runs prettier (YAML,
  Markdown, JSON), yamllint, ansible-lint (for Ansible repos), codespell,
  secret detection, trailing-whitespace, end-of-file-fixer, mixed-line-ending,
  and `pretty-format-json` with a stable key order. Check `.prettierignore`
  excludes generated/vendor files and any config that must keep its own order.
- **prek/pre-commit execution**: `prek run --all-files` (or `pre-commit run
--all-files`) is the gate. A first run that auto-fixes files is not clean;
  re-run until zero failures. CI skips use `SKIP`/`PREK_SKIP`, never the `ci:`
  block.
- **JSON/YAML/Markdown consistency**: JSON keys sorted where intended (excluding
  Renovate config); YAML indentation/warnings normalized; README tables and
  YAML examples are kept in sync with defaults/config files. A generated flag
  table that replaces the actionable YAML example is a usability regression -
  flag it.
- **Git hygiene**: check `git diff --cached` and `git diff` separately; staged
  work is preserved. `git diff --check HEAD` must pass. No commits made by the
  agent.
- **Docs**: README lists supported CI scenarios, how to run checks locally, and
  the exact runtime versions used in CI.

**Done when:** the formatter/linter gate passes twice in a row and docs match
the configs they describe.

### 6. Verify Ansible/Molecule projects (when present)

- One `molecule test` per scenario; report pass/fail and whether it runs clean.
- `molecule/default` symlink points to the newest supported Ubuntu scenario so
  a bare `molecule test` works.
- `dependency` uses Galaxy with `requirements.yml` containing `roles: []` and
  pinned collections; `roles_path` in `molecule.yml` points where roles actually
  live.
- `prepare` steps exist only when their playbooks exist; remove missing-file
  noise instead of tolerating it.
- CI matrix Python version matches the ansible-core requirement (for
  `ansible-core==2.22`, Python >= 3.13). A Python 3.12 matrix is a real CI bug.
- Idempotence failures: check for tasks that rewrite modes/state on every run
  (`unarchive mode:` fighting a `file mode:`, services toggled inside per-user
  includes). Tag genuinely non-idempotent checks with
  `molecule-idempotence-notest` only when justified.
- Grounded deprecation warnings (`oneline`/`tree` callbacks) are upstream
  ansible-core issues, not project config; report them as such.

**Done when:** every scenario has a result and every failure is classified as
project bug, environment/network issue, or upstream deprecation.

### 7. Cross-check playbooks against role variables and submodules

This catches the "all files look fine but nothing works" class.

- Parse every playbook with PyYAML; for each `roles:` entry, collect the passed
  keys, **including nested config dicts** such as `install_server_config`
  or `install_client_config`.
- Compare those keys against the role's `defaults/main.yml` + `vars/main.yml` in
  the standalone repo. Report unknown keys (dead config) and flags that moved
  between roles after a refactor.
- Do the same for the submodule copy at
  `ansible-env-setup/roles/<role>/`; report when standalone HEAD, submodule
  checkout HEAD, and the recorded gitlink differ. Until pointers are bumped,
  env-setup runs old role code.
- Check `pl_a_*` variables used in playbooks are defined in inventory files or
  locally in the playbook (or use `default()`).
- Check feature flags are set in the role that owns the feature (e.g. fonts in
  the client role after a move), not merely left in the old server block.

A small read-only audit loop is enough; do not hand-write a list of playbooks:

```python
import glob, yaml
from pathlib import Path

def leafkeys(d, prefix=""):
    out = set()
    if isinstance(d, dict):
        for k, v in d.items():
            out.add(prefix + str(k))
            out |= leafkeys(v, prefix + str(k) + ".")
    elif isinstance(d, list):
        for i in d:
            out |= leafkeys(i, prefix)
    return out

# Build defaults per role, then for each playbook/role invocation compare
# leafkeys(passed_config_dict, config_key + ".") against role defaults.
```

**Done when:** zero unknown role-variable keys and every submodule pointer
difference is reported (or explicitly marked as user-managed).

### 8. Branch protection / rulesets

- `gh api repos/{o}/{r}/rulesets` and `/branches/{branch}/protection`.
- If none: recommend a ruleset per the reference below, quoting the **actual**
  check names from step 2 (e.g. `CI`, `Run CodeQL`, `codecov/project`).
- If protection exists: verify required checks exist in CI, are not trivially
  skipped, and that `strict` matches the repo's merge method.
- Verify fork PR workflow approval is set to "Require approval for all external
  contributors" when the repo accepts outside contributions.

**Done when:** required check names match real check runs and approval/reset
behavior is documented.

### 9. Write the improvement report

Produce `GITHUB-PROJECT-IMPROVEMENT.md` in the repo root using the template
below. Chat summary: verdict per area (OK / needs action / manual), prioritized
fix list split into repo-file fixes the agent can propose vs. App/grant/settings
actions only the maintainer can do.

**Done when:** every finding has Problem / Fix / Where / Learn-more and the
manual-only list is explicit.

## Configuration reference

The write commands in this section are maintainer-only examples. The skill may
report or prepare them, but must never execute GitHub-side writes. Read-only
inventory commands may be used for the audit.

### Renovate - dependency updates

- Docs: https://docs.renovatebot.com · Schema:
  https://docs.renovatebot.com/renovate-schema.json
- Config locations: `renovate.json`, `.github/renovate.json`,
  `.renovaterc.json`, `.renovaterc`. Extend `config:recommended`.
- App: install "Renovate" (https://github.com/apps/renovate), grant the repo,
  then expect an onboarding PR.
- Minimal:
  ```json
  {
    "$schema": "https://docs.renovatebot.com/renovate-schema.json",
    "extends": ["config:recommended"],
    "dependencyDashboard": true,
    "lockFileMaintenance": { "enabled": true },
    "packageRules": [
      {
        "matchManagers": ["github-actions"],
        "rangeStrategy": "pin",
        "groupName": "GitHub Actions"
      },
      { "matchManagers": ["pep621"], "groupName": "Python dependencies" }
    ]
  }
  ```
- Gotchas: `addLabels`/`labels` must exist; keep `.github/renovate.json` out of
  recursive JSON key sorters if its order is meaningful; `dependencyDashboard`
  gives visibility; semantic commits auto-match conventional repos.

### Codecov - coverage reporting/status checks

- Docs: https://docs.codecov.com · Config:
  https://docs.codecov.com/docs/codecov-yaml · Action:
  https://github.com/codecov/codecov-action
- App: https://github.com/apps/codecov. Recent action versions allow tokenless
  upload via OIDC when `permissions: id-token: write` is set.
  ```yaml
  - name: Upload coverage
    uses: codecov/codecov-action@v7
    with:
      fail_ci_if_error: true
  ```
  With a token: `token: ${{ secrets.CODECOV_TOKEN }}`.
- Minimal `.codecov.yml`:
  ```yaml
  coverage:
    status:
      project:
        default:
          target: auto
          threshold: 0.5%
      patch:
        default:
          target: auto
  ```
- Gotchas: scope coverage to the shipped package (`--cov=<pkg>` matching
  `.coveragerc` `source`); one status per component in multi-language repos;
  `target: auto` without a threshold makes any decline red.

### pre-commit / prek - commit-time quality gates

- Docs: https://pre-commit.com · Hooks: https://pre-commit.com/hooks.html
- Execution options: pre-commit.ci App (the `ci:` block configures **only
  this**), or a GH Actions step with `pre-commit/action` or `j178/prek-action`.
- `prek run --all-files` is the fast local/CI wrapper for Python projects.
  First run may auto-fix; require a second clean run before calling it green.
- Skips in CI use `SKIP`/`PREK_SKIP`, e.g. `PREK_SKIP: no-commit-to-branch,mypy`.
- Renovate maintains hook `rev`s through its `pre-commit` manager.
- Recommended hook families: trailing whitespace, end-of-file newline, mixed
  line endings, YAML check, prettier (YAML/Markdown/JSON), yamllint, ansible-lint
  (Ansible repos), codespell, secret detection, pretty-format-json.
- Gotcha: a `ci:` block in a repo with no pre-commit.ci App is dead config.

### Required CI workflows (minimal recommended set)

- `ci.yml`: lint + type-check + tests on `push`/`pull_request` +
  `workflow_dispatch`, with:
  ```yaml
  concurrency:
    group: ci-${{ github.workflow }}-${{ github.event.pull_request.number || github.ref }}
    cancel-in-progress: true
  ```
- `codeql-analysis.yml`: scheduled + PR, `github/codeql-action`.
- Release: Release Drafter or release-please, one tool only.
- Optional: `actions/labeler`, `actions/stale`, matrix for supported runtimes.
- Security: `permissions: contents: read` by default, exact/SHA action pins,
  no secret echo, `persist-credentials: false` where possible,
  `step-security/harden-runner`, `woodruffw/zizmor` (config `.github/zizmor.yml`).
- `zizmor` 401 with an expired/personal token is a token problem, not a project
  config bug; report it as "refresh or unset token" rather than editing hooks.

### GitHub-side settings worth auditing (maintainer-only examples)

Prepare these commands; never execute them from the skill.

```sh
# Fork PR workflow approval: "Require approval for all external contributors"
gh api -X PUT "repos/$OWNER/$REPO/actions/permissions/fork-pr-contributor-approval" \
  --field approval_policy=all_external_contributors

# Least-privilege workflow defaults (two distinct endpoints)
gh api -X PUT "repos/$OWNER/$REPO/actions/permissions" \
  --field enabled=true --field allowed_actions=all --field sha_pinning_required=true
gh api -X PUT "repos/$OWNER/$REPO/actions/permissions/workflow" \
  --field default_workflow_permissions=read --field can_approve_pull_request_reviews=false

# Optional hardening
gh api -X PUT "repos/$OWNER/$REPO/vulnerability-alerts"
gh api -X PUT "repos/$OWNER/$REPO/private-vulnerability-reporting"
gh api -X PUT "repos/$OWNER/$REPO/automated-security-fixes"
gh repo edit "$OWNER/$REPO" --enable-secret-scanning --enable-secret-scanning-push-protection
gh api -X PUT "repos/$OWNER/$REPO/actions/permissions/artifact-and-log-retention" --field days=14
```

Fine-grained PAT template URLs can pre-fill `name`, `description`,
`target_name`, `expires_in`, and permission parameters (`contents=write`,
`administration=write`, etc.), but **cannot** pre-select repository access mode
or the selected repositories. Report that as a manual browser step.

### Release Drafter - draft changelog

- Repo: https://github.com/release-drafter/release-drafter
- Triggers: `push: branches: [main]` (living draft), optionally tag push and
  `workflow_dispatch`; permissions `contents: write` + `pull-requests: read`.
- v7 config uses `when:`/`semver-increment`/`conventional`; match the schema to
  the pinned action version. Only reference labels that exist.

### Labels - cross-cutting dependency

- Maintainer-only creation: `gh label create <name> --color <hex> --description "..."`.
  Never run it from this skill.
- Verify with `gh label list --json name` against Renovate, release, stale and
  labeler configs.
- Keep a tidy default set (`bug`, `enhancement`, `documentation`,
  `dependencies`, `help wanted`, `good first issue`, `security`, …).

### Dependabot

- Docs: https://docs.github.com/en/code-security/dependabot. Config:
  `.github/dependabot.yml`. Pick one bot of record; two bots duplicate PRs.

### Community files

- PR template: `.github/PULL_REQUEST_TEMPLATE.md`; issue templates:
  `.github/ISSUE_TEMPLATE/*.yml` + `config.yml`; discussion templates:
  `.github/DISCUSSION_TEMPLATE/*`.
- `SECURITY.md`: https://docs.github.com/en/code-security/getting-started/adding-a-security-policy
- `CODEOWNERS`, `CONTRIBUTING.md`, `LICENSE`, `AGENTS.md`, `FUNDING.yml`.
- Issue templates should route questions/feature requests to Discussions only
  when the corresponding category slug exists.

### Repo-local baseline reference

A clean project typically has:

```text
.editorconfig .gitattributes .gitignore
.pre-commit-config.yaml .prettierrc.yml .prettierignore .yamllint
.github/workflows/ .github/ISSUE_TEMPLATE/ .github/PULL_REQUEST_TEMPLATE.md
README.md CONTRIBUTING.md SECURITY.md LICENSE AGENTS.md
```

- Formatting is enforced by the hook stack, not by hand-editing generated
  files. Exclude generated/vendor paths and intentionally ordered configs from
  prettier/JSON sorting.
- `git diff --check HEAD` is a cheap whitespace/sanity gate; run it after the
  formatter hooks.
- Keep staged work intact: inspect `git diff --cached` and `git diff` separately.
  New edits must remain unstaged for review.
- README documentation should show the actual YAML/example users copy; do not
  replace a working example with a generated table just to make it exhaustive.
  Keep links/versions in examples synchronized with role/defaults files.

### Ansible/Molecule reference

- Roles: `defaults/ tasks/ meta/ vars/ handlers/ templates/ files/ molecule/
tests/`; `tasks/main.yml` is the seam, feature task files are included from
  it with explicit `when:` gates.
- `molecule/default` symlink → newest supported scenario; one `molecule test`
  per scenario; `prepare` only when the playbook exists.
- `requirements.yml`: `roles: []` plus pinned collections; `requirements.txt`
  pins ansible-core and test tooling; CI runtime must satisfy ansible-core.
- Per-user includes must not contain global side effects (service restarts,
  apt installs). Move those to a once-per-host include before the per-user loop.
- Prefers `ansible.builtin.command` plus `failed_when: false` over shell/grep
  where a simple status check suffices, but report deprecations from
  ansible-core itself as upstream, not project config.
- Idempotence: avoid module `mode:` values that fight a separate `file:` task;
  use `molecule-idempotence-notest` sparingly and with a reason.
- Network-dependent tasks (snap/deb/AppImage downloads) need retries/timeouts;
  distinguish network failure from role regression when reporting results.

### Common false positives / classification guide

- **Upstream deprecation** (`oneline`, `tree` callback warnings) - not a repo bug.
- **Network timeout** during download tasks - environment, not config.
- **Token error** from zizmor (401) - refresh/unset token, not workflow config.
- **File present but helper never fired** - app grant/permissions, not config.
- **Missing label** referenced by release/Renovate - real config bug even when
  the workflow file is valid.
- **Unknown role variable in playbook** - dead config after a refactor, real bug.
- **Submodule pointer drift** - env-setup runs old role code until bumped; user
  manages the commit/push sequence.

## Branch protection - best practice

Prefer **rulesets** (newer API) over classic protected branches.

- `pull_request` - require N approvals, dismiss stale reviews, require code
  owner review (`CODEOWNERS` must exist), resolve conversations, require last
  push approval.
- `required_status_checks` - `strict` = branch must be up to date; `contexts`
  = **exact** check names from CI (verify against real check runs). Include CI,
  CodeQL and Codecov when they exist.
- `deletion` + `non_fast_forward` - no branch deletion or force-push.
- `required_signatures` - signed commits.
- `required_linear_history` - squash-only history (match merge method).

Maintainer-only example (report it; do not execute):

```bash
gh api --method POST repos/{owner}/{repo}/rulesets \
  -f name='main protection' \
  -f target='branch' \
  -f enforcement='active' \
  -F conditions='{"ref_name":{"include":["refs/heads/main"],"exclude":[]}}' \
  -F rules='[
    {"type":"pull_request","parameters":{"required_approving_review_count":1,"dismiss_stale_reviews_on_push":true,"require_code_owner_review":true,"require_last_push_approval":true,"required_review_thread_resolution":true}},
    {"type":"required_status_checks","parameters":{"strict_required_status_checks_policy":true,"contexts":["CI","Run CodeQL","codecov/project"]}},
    {"type":"deletion"},
    {"type":"non_fast_forward"},
    {"type":"required_signatures"},
    {"type":"required_linear_history"}
  ]'
```

Docs: rulesets
(https://docs.github.com/en/repositories/configuring-branches-and-merges/managing-rulesets),
protected branches
(https://docs.github.com/en/repositories/configuring-branches-and-merges/rules/managing-protected-branches),
required status checks
(https://docs.github.com/en/repositories/configuring-branches-and-merges/rules/required-status-checks).

## Improvement report template

`GITHUB-PROJECT-IMPROVEMENT.md`:

```markdown
# GitHub Project Improvement - <owner>/<repo>

Date: <date> · Scope: <what was checked> · Tooling: <agent + skill version>

## Summary

| Area                | Status          | Note |
| ------------------- | --------------- | ---- |
| Renovate            | OK/ISSUE        | ...  |
| Codecov             | OK/ISSUE        | ...  |
| pre-commit          | OK/ISSUE        | ...  |
| CI/security         | OK/ISSUE        | ...  |
| Labels/templates    | OK/ISSUE        | ...  |
| Branch protection   | OK/ISSUE/MANUAL | ...  |
| Repo-local baseline | OK/ISSUE        | ...  |
| Ansible/Molecule    | OK/ISSUE/N/A    | ...  |

## What / How / Where

### 1. <Area>

- **Problem:** ... (evidence: file:line, API output, missing label `x`)
- **Fix:** exact config/JSON/UI steps
- **Where:** file path or URL (`Settings → ...`)
- **Learn more:** <link>

## Manual actions (agent cannot do, needs maintainer)

- GitHub App grant: ...
- Secret/branch-protection/settings changes: ...
- Submodule pointer bump after role commits: ...

## Optional decisions

- Dependabot vs Renovate; decouple lint from tests; fork PR approval policy;
  generated docs tables vs copyable YAML examples.
```

## Constraints

- Read-only for all GitHub-side state. Never create labels, change settings,
  update branch protection, post comments, merge, or write through the API, even
  when asked. Prepare recommendations and maintainer-only instructions instead.
- Evidence everywhere: quote check runs, PR authors, file:line, missing labels,
  submodule SHAs, formatter output.
- Never touch git history, branch protection rules themselves, or secrets.
- Inspect `git diff --cached` and `git diff` separately; preserve staged work.
  Leave AI-authored edits unstaged. Never stage, commit, amend, or reset unless
  explicitly asked.
- Distinguish what the audit can fix (repo files) from what only the maintainer
  can (App grants, secrets, protection rules, submodule bumps) - and say so.
- Verify _behavior_, not just file presence: a configured app that never fired
  is still broken.
- Keep findings actionable and minimal. Prefer one correct source of truth over
  an exhaustive duplicate table; flag documentation that drifts from config.
