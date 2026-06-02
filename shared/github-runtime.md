# GitHub Runtime Contract

Portable commands replace gh-aw `safe-outputs`, `repo-memory`, and sandbox isolation with direct `gh`/`git` usage, a git worktree, and a pinned tracking issue. Apply this contract for every agentic command unless a skill explicitly opts out.

## Parameters (set by each skill)

| Parameter | Example | Purpose |
|-----------|---------|---------|
| `COMMAND` | `perf-improver` | Skill name / slash command |
| `TITLE_PREFIX` | `[perf-improver] ` | PR and issue title prefix |
| `BRANCH_PREFIX` | `perf-assist` | Branch namespace: `<prefix>/<slug>` |
| `LABELS` | `automation,performance` | Comma-separated labels for PRs/issues |
| `DIMENSION_LABEL` | `performance` | Primary label for tracking issue search |
| `MAX_OPEN_PRS` | `8` | Skip new-PR tasks when at or above this count (scheduled/CI only) |
| `MAX_COMMENTS_PER_RUN` | `10` | Cap issue/PR comments per run |
| `MAX_NEW_PRS_PER_RUN` | `4` | Cap new draft PRs per run |
| `USE_TRACKING_ISSUE` | `true` | `false` for commands like code-simplifier |

## 1. Environment resolution

At the start of every run:

```bash
REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
DEFAULT_BRANCH=$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name)
```

- **CI run**: `GITHUB_ACTIONS=true`. Run URL: `$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID`
- **Local run**: Run URL is `local` (use current UTC timestamp in Run History)
- **Instructions**: from user message / `$ARGUMENTS` (local) or `COMMAND_INPUT` env (CI). Trim whitespace; empty = scheduled/full workflow mode.

Verify `gh auth status` succeeds before any GitHub operation.

## 2. Command mode vs scheduled mode

**Command mode** (non-empty instructions):

- Follow the user's instructions exclusively.
- Apply all guardrails (AGENTS.md, build/lint/test, AI disclosure, worktree for code changes).
- Skip round-robin tasks and optional reporting unless the user asked for them.
- Exit when done.

**Scheduled mode** (empty instructions):

- Run the skill's full workflow (improver playbook or simplifier flow).
- Apply PR-count guard in scheduled/CI mode only (see §6).

## 3. Worktree isolation

All code changes happen in an isolated worktree (local and CI):

```bash
TS=$(date -u +%Y%m%d-%H%M%S)
WORKTREE_DIR="../.agentic/${COMMAND}-${TS}"
BRANCH="${BRANCH_PREFIX}/run-${TS}"
git fetch origin "${DEFAULT_BRANCH}"
git worktree add "${WORKTREE_DIR}" -b "${BRANCH}" "origin/${DEFAULT_BRANCH}"
cd "${WORKTREE_DIR}"
```

- Do all edits, builds, tests, and commits inside the worktree.
- Push with `git push -u origin HEAD`.
- After the run, from the main repo checkout: `git worktree remove "${WORKTREE_DIR}" --force` (best effort; leave branch if cleanup fails).

CI runners are already isolated; still use a worktree branch so work matches local behavior.

## 4. GitHub operations (safe-output translation)

Use `gh` and `git` directly. Never merge PRs yourself.

### Create draft PR

```bash
gh pr create --draft \
  --title "${TITLE_PREFIX}<short summary>" \
  --label <labels from LABELS> \
  --body-file /tmp/pr-body.md \
  --head "${BRANCH}"
```

PR body must include 🤖 disclosure naming the command agent. Put measurements/reports in the body, not in commits.

### Push to existing PR branch

```bash
git push origin HEAD
gh pr comment <number> --body-file /tmp/comment.md
```

Only for PRs whose title starts with `TITLE_PREFIX`.

### Add comment

```bash
gh issue comment <number> --body-file /tmp/comment.md
# or
gh pr comment <number> --body-file /tmp/comment.md
```

Begin automated comments with: `🤖 *This is an automated response from <Agent Name>.*`

Respect `MAX_COMMENTS_PER_RUN`. Do not post duplicate or follow-up comments to yourself in one run; re-engage only after new human comments.

### Create issue

```bash
gh issue create \
  --title "${TITLE_PREFIX}<summary>" \
  --label <labels> \
  --body-file /tmp/issue-body.md
```

### Update issue

```bash
gh issue edit <number> --body-file /tmp/issue-body.md
```

For tracking issue updates, only edit the command's pinned Activity & Memory issue.

## 5. Memory: pinned tracking issue

When `USE_TRACKING_ISSUE=true`:

1. **Find or create** one open issue titled `[<COMMAND>] Activity & Memory` with label `DIMENSION_LABEL`. Pin it if the repo allows.
2. **Read at start**: parse human sections + JSON in `<details><summary>agent-memory</summary>`.
3. **Write at end**: rewrite the issue body (see improver-playbook Task 7 for format).

### agent-memory JSON schema

```json
{
  "version": 1,
  "lastRunUtc": "2026-06-02T12:00:00Z",
  "lastRunUrl": "https://github.com/owner/repo/actions/runs/123",
  "taskLastRun": { "task1": "2026-06-01T...", "task2": "..." },
  "backlogCursor": {},
  "validatedCommands": {},
  "backlog": [],
  "workInProgress": null,
  "completedWork": [],
  "checkedOffActions": [],
  "notes": []
}
```

Memory may be stale. Verify against current issues/PRs before acting.

### Run History trimming

Keep the **most recent 20** run entries in the issue body. Older entries may be summarized in `notes` inside agent-memory.

## 6. PR-count guard (scheduled/CI only)

Before Tasks that create new PRs:

```bash
COUNT=$(gh pr list --repo "$REPO" --state open \
  --search "in:title \"${TITLE_PREFIX}\"" --json number --jq 'length')
```

If `COUNT >= MAX_OPEN_PRS`: skip Task 3 (implement) and new PR creation; still run maintenance (Task 4), comments (Task 5), and tracking issue update (Task 7).

**Command mode** and **workflow_dispatch with instructions** bypass this guard.

## 7. Guardrails

- **Never merge** pull requests.
- **Read `AGENTS.md`** before any PR work (if present).
- **Build, format, lint, test** before every PR. Your failures → no PR. Infrastructure failures → PR allowed with documented Test Status.
- **No new dependencies** without a tracked issue discussion first.
- **No breaking changes** without maintainer approval via issue.
- **Small, focused PRs** — one goal per PR.
- **Exclude generated files** from commits (reports, coverage, profiler output).
- **AI transparency**: 🤖 disclosure on every comment, PR, and issue.
- **Anti-spam**: max caps per run; no self-reply chains.
- **Protected files**: if a change would touch clearly protected paths (LICENSE, SECURITY, etc.), open an issue instead of a PR.

## 8. Permissions

| Context | Needs |
|---------|--------|
| Local | `gh auth login` with repo write |
| CI | `GITHUB_TOKEN` or PAT with `contents`, `issues`, `pull-requests` write |

## 9. Pre-flight checklist

1. Resolve `REPO`, `DEFAULT_BRANCH`, instructions, run URL
2. Load tracking issue + agent-memory (if enabled)
3. Apply PR-count guard (if scheduled)
4. Create worktree when making code changes
5. Execute skill workflow
6. Update tracking issue + agent-memory
7. Remove worktree (best effort)
