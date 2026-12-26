---
name: prioritize
description: >-
  Rank a project's open tickets and open roadmap items together on a RICE score (reach from the
  project's docs/prioritization-context.md, severity from the triage labels, confidence, effort
  from the complexity labels), write the ranking to docs/backlog-priorities.md and, once reviewed,
  set the priority:p0 to p3 labels. Run manually after a release, or when the roadmap or the
  context changes.
disable-model-invocation: true
# Read-only until the review: the ranking file and the label edits are prompted. git commands stay
# read-only; gh only lists here, and gh issue edit and gh label create are prompted.
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git status:*)
  - Bash(git cat-file -p:*)
  - Bash(git ls-tree:*)
  - Bash(git rev-parse:*)
  - Bash(git branch --show-current)
  - Bash(git log -1 --format=%cs refs/remotes/origin/HEAD)
  - Bash(git symbolic-ref --short refs/remotes/origin/HEAD)
  - Bash(gh issue list:*)
  - Bash(gh label list:*)
---

<!--
The score, the four scales, the thresholds, the adjustment rules, the project context and the
ranking's content in this skill are derived from collaboration/backlog-prioritization.md in
cyrillrx/coding-conventions, and the ticket labels it reads from collaboration/issue-labels.md.
Keep them in sync with /sync-plugins.
-->

## Context

- Default branch, as its remote-tracking ref: !`git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || echo "unresolved: ask"`
- Ranked revision (tip of the default branch, as last fetched): !`git rev-parse --short refs/remotes/origin/HEAD 2>/dev/null || echo "unresolved: ask"`
- Date of that revision: !`git log -1 --format=%cs refs/remotes/origin/HEAD 2>/dev/null || echo "unresolved"`
- Current branch: !`git branch --show-current`
- Uncommitted changes: !`git status --short`
- Project context at that revision: !`git ls-tree --name-only refs/remotes/origin/HEAD docs/prioritization-context.md 2>/dev/null | grep . || echo "missing"`
- Previous ranking at that revision: !`git ls-tree --name-only refs/remotes/origin/HEAD docs/backlog-priorities.md 2>/dev/null | grep . || echo "none"`

## Your task

Rank the project's open tickets and open roadmap items on one score, following [Backlog Prioritization](https://github.com/cyrillrx/coding-conventions/blob/main/collaboration/backlog-prioritization.md), so the next piece of work is the one that brings the most value per day spent. Write the ranking, show it, and set the labels only once the project's owner has reviewed it.

### Step 1: Read the inputs

- **Pin the revision.** Read every file at the ranked revision above (`git cat-file -p <sha>:<path>`), never from the working tree. If the default branch reads "unresolved", ask the user to run `git remote set-head origin --auto`; if it looks stale, ask them to fetch. Never fetch, check out or stash yourself.
- **The project context**, `docs/prioritization-context.md`. If it is missing, stop: reach cannot be read from the code. Offer to draft it with the user, from what it must hold; the ranking runs once it is on the default branch:
  - who the users are (end users, testers, the team itself), and how many, roughly;
  - a reach from 0 to 10 for each functional area, and the areas nobody uses today;
  - what weighs on severity in this project, read when its labels are set (for instance, no installed base yet, so local data loss weighs less);
  - where the roadmap lives.
- **The open tickets**: `gh issue list --state open --limit 500 --json number,title,labels,body`. A ticket missing one of its `severity:*`, `impact:*` or `complexity:*` labels has not been triaged: list it apart, unscored, and point to `/git-workflow:triage-findings`. Never invent its labels.
- **The open roadmap items**, from the file the context names. A checked item is done; a section whose items are all checked is skipped.
- **The previous ranking**, when there is one: an item whose level moves is noted as such in the new one.

### Step 2: Score every item

```
Score = Reach × Severity × Confidence / Effort
```

Each value measures one thing: how many users in reach, how much for each of them in severity. An edge case is a low reach, not a low severity.

**Reach**, from 1 to 10: the share of active users who meet the item in a release cycle. The context's reach for the item's area is a ceiling: an item takes the share of the area's users who meet it, so a rare path in an area at 8 can read 1 or 2. An item that touches several areas takes the highest of their reaches. An item's reach never goes below 1, even where its area's is 0.

- A **new area** (a roadmap phase that does not exist yet) takes the reach its users are expected to have, and its confidence drops to 50 % at most.
- A **technical item** takes the reach of the area it protects or speeds up: a CI guard on the data every screen reads has the reach of that data.

**Severity**, from the `severity:*` label:

| Label              | Severity |
|--------------------|----------|
| `severity:blocker` | 3        |
| `severity:major`   | 2        |
| `severity:minor`   | 1        |
| `severity:nit`     | 0.5      |

An `impact:technical` item counts half its severity. A roadmap item takes the severity it would have as a feature ticket: `major` when users cannot complete a task the product is for, `minor` when they can by a detour, `nit` when it is a nicety.

**Confidence**:

| Confidence | When                                                                                    |
|------------|-----------------------------------------------------------------------------------------|
| 100 %      | Reach and severity are measured or observed; effort is known                            |
| 80 %       | A solid estimate: the code was read, the defect reproduced or the scope settled         |
| 50 %       | A guess: no PRD yet, no measure, an effect not verified                                 |
| 20 %       | A latent defect that no current data or path triggers, but that nothing prevents either |

Read the code a ticket cites before giving it 80 %: a ticket whose defect is already fixed is reported as such, not ranked.

**Effort**, in person-days, test, review and verification included. The `complexity:*` label gives a ticket its default: `S` = 0.25, `M` = 1, `L` = 3. An item known better than its label (an `L` clearly larger, a roadmap item with a PRD) is estimated in days directly. A roadmap item without a PRD is estimated too, and its confidence is 50 % at most.

### Step 3: Turn scores into levels

| Label         | Score        | Meaning                           |
|---------------|--------------|-----------------------------------|
| `priority:p0` | 10 and above | Next: the most value per day      |
| `priority:p1` | From 2 to 10 | Soon                              |
| `priority:p2` | From 1 to 2  | When the area is next touched     |
| `priority:p3` | Below 1      | Not planned until something moves |

A score on a boundary takes the higher level. Then apply the three rules, in this order:

- **Blockers first.** A `severity:blocker` is `priority:p0`, whatever its score.
- **Prerequisites inherit.** An item that another item needs takes at least that item's priority. Read the dependencies from the roadmap, the PRDs it links and the tickets' bodies.
- **Work together.** Items that touch the same files or the same concept are named as one batch, ranked at the priority of its highest item, which each member's label carries.

A roadmap item carries no label: the ranking is where its priority lives.

### Step 4: Write the ranking

The default branch is the remote-tracking ref above without its `origin/` prefix: `origin/main` is `main`. When the current branch is not the default branch, or there are uncommitted changes, ask the user where to write the ranking rather than adding it to unrelated work. Otherwise write `docs/backlog-priorities.md`, replacing the previous one, in English and following the [documentation conventions](https://github.com/cyrillrx/coding-conventions/blob/main/conventions/docs-conventions.md): no hard wrap, no em dash, aligned tables.

```markdown
# Backlog Priorities

> **Ranked revision**: `<sha>` (<date>) on `<default branch>` | **Method**: [Backlog Prioritization](https://github.com/cyrillrx/coding-conventions/blob/main/collaboration/backlog-prioritization.md), reach from [`prioritization-context.md`](prioritization-context.md).

## Ranking

| Level | Item | Reach | Severity | Confidence | Effort | Score | Note |
|-------|------|-------|----------|------------|--------|-------|------|

## Batches

<!-- One line per batch: its members and the level they share. -->

## Not ranked

<!-- Tickets not triaged yet, and tickets found already fixed, one line each. Delete the section if empty. -->
```

The table is ordered by level, then by score within a level. An item is a ticket (`#123 <title>`) or a roadmap item (`Roadmap: <item>`). The note says in a few words what drove the score, a rule that moved its level, or its move since the previous ranking.

### Step 5: Review, then label

Show the user the ranking: the p0 and p1 items in full, a count per level for the rest, the batches, the tickets not ranked. Then stop and ask whether to set the labels. The owner may change a value: rescore, rewrite the file, and show the change.

Once approved:

1. Check with `gh label list` that the four `priority:*` labels exist. Create any that is missing:

   ```bash
   gh label create "priority:p0" --color 000000 --description "Next: the most value per day"
   gh label create "priority:p1" --color 555555 --description "Soon"
   gh label create "priority:p2" --color 999999 --description "When the area is next touched"
   gh label create "priority:p3" --color dddddd --description "Not planned until something moves"
   ```

2. For each ranked ticket whose `priority:*` label differs from its level, `gh issue edit <n> --remove-label <old> --add-label <new>`, with `--add-label` alone when it has none. A ticket that leaves the ranking (not triaged, or found already fixed) loses its `priority:*` label, except a `severity:blocker`, which keeps `priority:p0`.
3. Never commit the ranking unless the user asks. With a `/commit` skill, use it.

## Rules

- Never rank a ticket that has not been triaged, and never set its triage labels here.
- Never set a label before the owner has reviewed the ranking.
- The score orders items; its absolute value means nothing outside the backlog it was computed on.
