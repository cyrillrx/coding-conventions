# Backlog Prioritization

Triage scores a ticket on its own: what it costs to leave, what it costs to fix. It does not say what to do next across a whole backlog, where a cheap fix seen by every user competes with a feature only a few will open, and where roadmap items have no ticket at all. This document ranks both on one score, a RICE score whose impact is the triage severity, so the next piece of work is the one that brings the most value per day spent.

It applies to a project's open tickets and to the open items of its roadmap, together. It reads the [Issue Labels](issue-labels.md) a ticket already carries as points on its scales, so a ticket is never scored twice.

## 1. The score

Each item gets four values, and one score:

```
Score = Reach × Severity × Confidence / Effort
```

| Value      | Question it answers                                   | Scale                                         |
|------------|-------------------------------------------------------|-----------------------------------------------|
| Reach      | How many users meet it?                               | 1 to 10 ([§2](#2-reach))                      |
| Severity   | How much does it weigh on each of them?               | 3, 2, 1, 0.5 ([§3](#3-severity))              |
| Confidence | How sure are we of the three other values?            | 100 %, 80 %, 50 %, 20 % ([§4](#4-confidence)) |
| Effort     | How many days does it take, test and review included? | Days ([§5](#5-effort))                        |

Each value measures one thing: how many users in reach, how much for each of them in severity. An edge case is a low reach, not a low severity.

## 2. Reach

Reach is the share of active users who meet the item in a release cycle, from 1 to 10. The **project context** ([§7](#7-project-context)) gives a reach from 0 to 10 per functional area, and that reach is a ceiling: an item takes the share of the area's users who meet it, so a rare path in an area at 8 can read 1 or 2. An item that touches several areas takes the highest of their reaches. An item's reach never goes below 1, even where its area's is 0: a zero would cancel the score, and the item would never be weighed on its severity and effort.

- A **new area** (a roadmap phase that does not exist yet) takes the reach its users are expected to have, and its confidence drops to 50 % at most.
- A **technical item** takes the reach of the area it protects or speeds up: a CI guard on the data every screen reads has the reach of that data.

## 3. Severity

Severity is what the item weighs on each user who meets it. It is read from the `severity:*` label, on the scale of [Code Review Triage](code-review-triage.md#2-severity), with the feature reading of [Issue Labels](issue-labels.md#2-scoring-a-ticket) §2:

| Label              | Severity |
|--------------------|----------|
| `severity:blocker` | 3        |
| `severity:major`   | 2        |
| `severity:minor`   | 1        |
| `severity:nit`     | 0.5      |

An `impact:technical` item counts half its severity, since its effect on users is indirect. A roadmap item has no label: it takes the severity it would have as a feature ticket.

## 4. Confidence

| Confidence | When                                                                                    |
|------------|-----------------------------------------------------------------------------------------|
| 100 %      | Reach and severity are measured or observed; effort is known                            |
| 80 %       | A solid estimate: the code was read, the defect reproduced or the scope settled         |
| 50 %       | A guess: no PRD yet, no measure, an effect not verified                                 |
| 20 %       | A latent defect that no current data or path triggers, but that nothing prevents either |

## 5. Effort

Effort is in person-days and covers the test, the review and the verification, not just the edit. The `complexity:*` label gives a ticket its default: `S` = 0.25, `M` = 1, `L` = 3. These are above the triage's minutes and hours because a ticket is its own PR, whose review, CI and merge set a floor whatever the edit.

An item known better than its label (an `L` clearly larger, a roadmap item with a PRD) is estimated in days directly, on the same scale. A roadmap item without a PRD is estimated too, and its confidence is 50 % at most.

## 6. From score to priority

Scores turn into four priority levels (a score on a boundary takes the higher level), carried as a `priority:*` label on each ticket:

| Label         | Score        | Meaning                           |
|---------------|--------------|-----------------------------------|
| `priority:p0` | 10 and above | Next: the most value per day      |
| `priority:p1` | From 2 to 10 | Soon                              |
| `priority:p2` | From 1 to 2  | When the area is next touched     |
| `priority:p3` | Below 1      | Not planned until something moves |

The thresholds read in tickets that half the users meet, at 80 % confidence: an `S` ticket is p0 from `minor` and p1 at `nit`; an `M` ticket is p1 below `blocker`; an `L` ticket is p1 at `major`, p2 at `minor` and p3 at `nit`.

Three rules adjust the level the score gives:

- **Blockers first.** A `severity:blocker` is `priority:p0`, whatever its score.
- **Prerequisites inherit.** An item that another item needs takes at least that item's priority: an export that a backup depends on is ranked with the backup.
- **Work together.** Items that touch the same files or the same concept are named as one batch, ranked at the priority of its highest item, which each member's label carries, so that one change does not rewrite the previous one.

A roadmap item has no ticket, so it carries no label: the ranking ([§8](#8-the-ranking)) is where its priority lives.

## 7. Project context

Reach cannot be read from the code. Each project keeps it in `docs/prioritization-context.md`:

- who the users are (end users, testers, the team itself), and how many, roughly;
- a reach from 0 to 10 for each functional area, and the areas nobody uses today;
- what weighs on severity in this project, read when its labels are set (for instance, no installed base yet, so local data loss weighs less);
- where the roadmap lives.

The context is updated when usage changes, not at every ranking.

## 8. The ranking

A ranking scores every open ticket and every open roadmap item, then:

1. writes the result to `docs/backlog-priorities.md`, replacing the previous one: one table ordered by level, then by score within a level, with the four values, the score, the level and a short note per item, the batches, and the date and revision it was computed at. Git history keeps the earlier rankings;
2. sets the `priority:*` label on each ticket, once the project's owner has reviewed the table.

Rank again after a release, when the roadmap changes, or when the context does. Between two rankings, a new ticket waits for the next one, after every ranked ticket and without a `priority:*` label, except a `severity:blocker`, which is `priority:p0` at once.

## 9. Setting up a repository

Colours are one grey scale, darker for sooner, so a priority is never read as a severity:

```bash
gh label create "priority:p0" --color 000000 --description "Next: the most value per day"
gh label create "priority:p1" --color 555555 --description "Soon"
gh label create "priority:p2" --color 999999 --description "When the area is next touched"
gh label create "priority:p3" --color dddddd --description "Not planned until something moves"
```
