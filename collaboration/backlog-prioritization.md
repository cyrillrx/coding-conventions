# Backlog Prioritization

Triage scores a ticket on its own: what it costs to leave, what it costs to fix. It does not say what to do next across a whole backlog, where a cheap fix seen by every user competes with a feature only a few will open, and where roadmap items have no ticket at all. This document ranks both on one scale, RICE, so the next piece of work is the one that brings the most value per day spent.

It applies to a project's open tickets and to the open items of its roadmap, together. It reuses the [Issue Labels](issue-labels.md) a ticket already carries rather than scoring it twice.

## 1. The score

Each item gets four values, and one score:

```
Score = Reach × Impact × Confidence / Effort
```

| Value      | Question it answers                                   | Scale                                              |
|------------|-------------------------------------------------------|----------------------------------------------------|
| Reach      | How many users meet it?                               | 0 to 10, from the project context ([§2](#2-reach)) |
| Impact     | How much does it change for each of them?             | 3, 2, 1, 0.5, 0.25 ([§3](#3-impact))               |
| Confidence | How sure are we of the three other values?            | 100 %, 80 %, 50 %, 20 % ([§4](#4-confidence))      |
| Effort     | How many days does it take, test and review included? | Days ([§5](#5-effort))                             |

The score orders items; its absolute value means nothing outside the backlog it was computed on.

## 2. Reach

Reach is the share of active users who meet the item in a release cycle, on a 0 to 10 scale. It is read from the **project context** ([§7](#7-project-context)), which gives a reach per functional area: an item takes the reach of the area it touches, and an item that touches several takes the highest of their reaches. An item's reach never goes below 1, even where its area's is 0: a zero would cancel the score, and the item would never be weighed on its impact and effort.

- A **user-facing item** takes the reach of its area. An area nobody uses today has a reach of 1, whatever its size.
- A **new area** (a roadmap phase that does not exist yet) takes the reach its users are expected to have, and its confidence drops to 50 % at most.
- A **technical item** takes the reach of the area it protects or speeds up: a CI guard on the data every screen reads has the reach of that data. A cleanup that protects no area has a reach of 1.

## 3. Impact

Impact is what the item changes for each user it reaches.

| Impact | Meaning                                                                                      | Usual label                                                    |
|--------|----------------------------------------------------------------------------------------------|----------------------------------------------------------------|
| 3      | Crash, data loss or security hole on a common path; or the capability the product exists for | Defect `severity:blocker`                                      |
| 2      | A task users cannot complete today, or a new capability they ask for                         | Feature `severity:major`                                       |
| 1      | Wrong behavior users notice, or a task they complete only by a detour                        | Defect `severity:major`; feature `severity:minor`              |
| 0.5    | An edge case, a rare path, or a nicety users would miss                                      | Defect `severity:major` on a rare path; feature `severity:nit` |
| 0.25   | Cosmetic; or technical work whose effect on users is indirect                                | Defect `severity:nit`; `impact:technical`                      |

The label column is a starting point, not the rule: a feature `severity:major` reads 2, or 3 when it is the capability the product exists for. Severity scores the consequence of shipping one defect, impact scores the value of the item to the user. RICE's Impact is a magnitude, not the `impact:*` label, which says who pays: only `impact:technical` changes the reading, scored 0.25, or 0.5 when it prevents regressions in a used area; `impact:both` is read on its functional effect.

## 4. Confidence

| Confidence | When                                                                                    |
|------------|-----------------------------------------------------------------------------------------|
| 100 %      | Reach and impact are measured or observed; effort is known                              |
| 80 %       | A solid estimate: the code was read, the defect reproduced or the scope settled         |
| 50 %       | A guess: no PRD yet, no measure, an effect not verified                                 |
| 20 %       | A latent defect that no current data or path triggers, but that nothing prevents either |

## 5. Effort

Effort is in person-days and covers the test, the review and the verification, not just the edit.

- A **ticket** takes it from its `complexity:*` label: `S` = 0.25, `M` = 1, `L` = 3: these are above the triage's minutes and hours because a ticket is its own PR, whose review, CI and merge set a floor whatever the edit. An `L` that is clearly larger is estimated in days instead.
- A **roadmap item** has no label: estimate it in days, from its PRD when it has one. Without a PRD, its confidence is 50 % at most.

## 6. From score to priority

Scores turn into four priority levels (a score on a boundary takes the higher level), carried as a `priority:*` label on each ticket:

| Label         | Score       | Meaning                           |
|---------------|-------------|-----------------------------------|
| `priority:p0` | 5 and above | Next: the most value per day      |
| `priority:p1` | From 2 to 5 | Soon                              |
| `priority:p2` | From 1 to 2 | When the area is next touched     |
| `priority:p3` | Below 1     | Not planned until something moves |

The thresholds read in tickets at 80 % confidence, the usual one for an estimated reach: an `S` ticket that half the users meet scores above 5 as soon as its impact is above cosmetic, so p0 gathers the quick wins users notice and a cosmetic fix lands in p1; 2 is an `M` ticket with an impact of 0.5 on an area half the users meet; 1 is an `M` cosmetic or technical ticket on that same area, so p3 holds the work nobody would notice soon.

Three rules adjust the level the score gives:

- **Blockers first.** A `severity:blocker` is `priority:p0`, whatever its score.
- **Prerequisites inherit.** An item that another item needs takes at least that item's priority: an export that a backup depends on is ranked with the backup.
- **Work together.** Items that touch the same files or the same concept are named as one batch, ranked at the priority of its highest item, which each member's label carries, so that one change does not rewrite the previous one.

A roadmap item has no ticket, so it carries no label: the ranking ([§8](#8-the-ranking)) is where its priority lives.

## 7. Project context

Reach cannot be read from the code. Each project keeps it in `docs/prioritization-context.md`:

- who the users are (end users, testers, the team itself), and how many, roughly;
- a reach from 0 to 10 for each functional area, and the areas nobody uses today;
- what weighs on impact in this project (for instance, no installed base yet, so local data loss weighs less);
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
