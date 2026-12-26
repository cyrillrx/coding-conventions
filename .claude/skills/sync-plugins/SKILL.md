---
name: sync-plugins
description: Regenerate the marketplace plugin skills from the convention docs. Run after editing any file in collaboration/ or conventions/.
disable-model-invocation: true
allowed-tools:
  - Read
  - Edit
  - Write
  - Grep
  - Bash(git status:*)
  - Bash(git diff:*)
  - Bash(git ls-files:*)
  - Bash(claude plugin validate:*)
---

# Sync plugins from conventions

This repository keeps two layers in sync:

- **Source of truth**: the human-readable convention docs in `collaboration/` and `conventions/`. They never depend on AI tooling.
- **Derived artifacts**: the Claude Code plugin skills under `plugins/`, distilled from those docs.

When a convention doc changes, the derived skills must be regenerated so the plugins stay faithful to the docs. This skill does that regeneration; it is the only sanctioned way to edit the generated parts of the skills.

## Source → derived mapping

| Source doc(s)                                                                 | Derived skill                                                                 | What is derived |
|-------------------------------------------------------------------------------|-------------------------------------------------------------------------------|---|
| `collaboration/git-and-collaboration.md`                                      | `plugins/git-workflow/skills/commit/SKILL.md`                                 | Commit format, types table, authorship rule, grouping |
| `collaboration/git-and-collaboration.md`                                      | `plugins/git-workflow/skills/address-review/SKILL.md`                         | The authorship rule in the commit step |
| `collaboration/code-review-comments.md`                                       | `plugins/git-workflow/skills/address-review/SKILL.md`                         | The five response outcomes and their criteria, the rationale column, reply tone per response, and which threads get resolved. It does not score: that stays with `triage-findings` |
| `collaboration/code-review-triage.md`                                         | `plugins/git-workflow/skills/triage-findings/SKILL.md`                        | Five axes, severity/impact/complexity scales, the effect on simplicity, decision grid and overrides, follow-up ownership rules |
| `collaboration/issue-labels.md`                                               | `plugins/git-workflow/skills/triage-findings/SKILL.md`                        | The three labels a follow-up ticket carries, and the label set to create when a GitHub repository lacks it |
| `collaboration/code-review-triage.md` (§6 and §7)                             | `plugins/git-workflow/skills/address-review/SKILL.md`                         | Deferral ownership and trace, the escalation to `triage-findings`. It does not score, so it carries neither the scales nor the grid. |
| `collaboration/pull-request-descriptions.md`, `git-and-collaboration.md` (§7) | `plugins/git-workflow/skills/pull-request/SKILL.md`                           | The diff-of-record rules, the two-way reconciliation, the section lifecycle, the title rules, and the template's section list. It does not score findings; the 🔁 section only records what `triage-findings` decided. |
| `collaboration/code-review-loop.md`                                           | `plugins/git-workflow/skills/review-loop/SKILL.md`                            | Round 0, the round, the stop conditions and the cap, the closing order, the status labels. It does not score findings nor word replies: it calls `triage-findings` and `address-review` for that. |
| `collaboration/code-review-loop.md` (§3)                                      | `plugins/git-workflow/skills/triage-findings/SKILL.md`                        | The review axes of the review Step 1 launches (correctness on code, the prose review on prose, conformance on every file), and the conformance finding's cited rule. Which documents the subagent reads is the skill's mechanics |
| `collaboration/prose-review.md`                                               | `plugins/git-workflow/skills/review-prose/SKILL.md`                           | The two kinds of prose document, both sets of questions, the rule that a finding changes an answer, altitude findings asking for removal, the one-pass rule and its `--facts` pass, the mixed-change rules and the output block. Finding the documents and reading around them is the skill's mechanics; scoring stays with `triage-findings` |
| `collaboration/prose-review.md` (§1, §3, §5, §6)                              | `plugins/git-workflow/skills/triage-findings/SKILL.md`                        | How Step 1 splits the changed files by type and routes prose to `review-prose`, never to `/code-review`, `--facts-review` to its `--facts` pass, and the override that a finding changing none of the answers is ❌ |
| `collaboration/prose-review.md` (§5)                                          | `plugins/git-workflow/skills/review-loop/SKILL.md`                            | One prose review per loop, plus one per changed decision or prescription: `--prose-review <paths>\|none` and `--facts-review` for documents a fix only reworded, from round 2, read from the log, and the `--auto` stop on a fix that changes one |
| `conventions/kotlin-conventions.md`                                           | `plugins/kotlin-conventions/conventions/kotlin-conventions.md`                | A verbatim copy the plugin's SessionStart hook points the agent to, rather than prints: it exceeds what a hook can inject (see Notes). `coding-conventions.md` comes from the `coding-conventions` plugin, which the plugin descriptions tell users to pair it with |
| `conventions/compose-conventions.md`                                          | `plugins/compose-conventions/conventions/compose-conventions.md`              | A verbatim copy, pointed to the same way. It builds on `kotlin-conventions.md`, which comes from the `kotlin-conventions` plugin, never from a second copy here |
| `conventions/compose-viewmodel-conventions.md`                                | `plugins/compose-conventions/conventions/compose-viewmodel-conventions.md`    | A verbatim copy, pointed to by the same hook, for writing ViewModels and their state |
| `conventions/compose-testing-conventions.md`                                  | `plugins/compose-conventions/conventions/compose-testing-conventions.md`      | A verbatim copy, pointed to by the same hook, for writing ViewModel tests and end-to-end flows |
| `conventions/desktop-distribution-conventions.md`                             | `plugins/compose-conventions/conventions/desktop-distribution-conventions.md` | A verbatim copy, pointed to by the same hook as the Compose ones: it concerns a Compose app with a Desktop target, so it rides with that plugin rather than a plugin of its own |
| `conventions/coding-conventions.md`                                           | `plugins/coding-conventions/conventions/coding-conventions.md`                | A verbatim copy, injected by the plugin's SessionStart hook: the installed plugin cannot read files outside its own folder |
| `conventions/docs-conventions.md`                                             | `plugins/coding-conventions/conventions/docs-conventions.md`                  | A verbatim copy, pointed to rather than printed: a PostToolUse hook names it whenever a Markdown file is edited or written, so sessions that write no Markdown do not carry it |
| `conventions/docs-conventions.md`                                             | `plugins/*/skills/{audit,commit,prioritize,pull-request}/SKILL.md`            | By restatement only: the few rules a skill recalls for the Markdown or the commit text it writes (such as no hard wrap, no em dash, aligned tables) |
| `collaboration/project-audit.md`                                              | `plugins/project-health/skills/audit/SKILL.md`                                | Derived: the scope rules, the severity table and both grade grids are copied verbatim, the rest is restated as the skill's steps; keep the grid version in step |
| `conventions/{kotlin,go,rust}-conventions.md`                                 | `plugins/project-health/skills/audit/SKILL.md`                                | By link only: the "latest stable" language line each doc carries, used as the obsolescence reference until a dedicated toolchain policy replaces it |
| `collaboration/backlog-prioritization.md`                                     | `plugins/project-health/skills/prioritize/SKILL.md`                           | The score, the four scales, the thresholds and the three adjustment rules, copied; what the project context holds; the ranking's content and the label setup. Reading the tickets and the roadmap (a ticket found already fixed is reported, not ranked), the review before labelling, and clearing the label of a ticket that leaves the ranking are the skill's mechanics |
| `collaboration/issue-labels.md`                                               | `plugins/project-health/skills/prioritize/SKILL.md`                           | The three triage labels a ticket must carry to be ranked, and the feature reading of severity for roadmap items |
| _not yet created_: `conventions/rust-conventions.md`                          | `plugins/rust-conventions/` (to create)                                       | - |
| _not yet created_: `conventions/go-conventions.md`                            | `plugins/go-conventions/` (to create)                                         | - |
| _not yet created_: `conventions/bruno-conventions.md`                         | `plugins/bruno-conventions/` (to create)                                      | - |

Beyond its verbatim copy above, `conventions/docs-conventions.md` governs every Markdown file in the repository; step 2 of the procedure covers that.

## Procedure

1. Run `git diff` (and `git status`) to see which convention docs changed since the last sync.
2. For each changed source doc, open the derived skill(s) from the mapping above. If `conventions/docs-conventions.md` changed, also re-check every Markdown file in the repository (`git ls-files '*.md'`) against its current rules, and fix what no longer complies. Its rules govern how every `.md` file is written, derived or not (repo-local skills, `AGENTS.md` and `README.md` included), so its mapping row alone does not cover it.
3. Regenerate **only the derived content** (the convention rules, format tables, and knowledge body) to match the current docs. **Preserve the skill-specific mechanics** that are not in the docs: the frontmatter (`name`, `description`, `allowed-tools`, `argument-hint`), the workflow steps (plan-then-execute, GraphQL triage flow), and the generated-from header comment.
4. Each derived `SKILL.md` keeps its header comment naming its source doc(s) and pointing back to `/sync-plugins`.
5. **A rule may be derived into as many skills as need it**: that is what derivation is for, and this procedure keeps the copies in step. What must never happen is a skill carrying a rule no doc owns, or one whose source is not declared in the mapping above: an undeclared derivation is never regenerated, and that is how two skills drift apart. Skills are told apart by their data source and their action perimeter, not by which rules they restate.
6. If a new convention doc has no plugin yet (rust/go/bruno), either create the plugin (manifest under `.claude-plugin/plugin.json`, skill under `skills/<name>/SKILL.md`, and an entry in `.claude-plugin/marketplace.json`) or leave it; note the decision to the user.
7. If the set of plugins or skills changed (one added, removed, or renamed), update the plugin table in `README.md`, the structure block in `AGENTS.md`, the plugin list in `collaboration/repository-setup.md` (settings example and `enabledPlugins` bullet), the `keywords` **and** `description` in the plugin's `plugin.json`, and the plugin `description` in `.claude-plugin/marketplace.json`: all six are maintained by hand and drift silently. The two descriptions say the same thing in two files: `plugin.json` is what Claude Code shows for the installed plugin, `marketplace.json` what it shows in the listing. On a rename, also search the whole repository for the old name: other places name plugins too, such as the install example in `README.md` and other plugins' descriptions.
8. Validate the result with `claude plugin validate .`: it must pass (the advisory `version` warnings, one per plugin, are intentional and expected).
9. Show the resulting `git diff` for the regenerated skills and ask the user to review before committing. Do not commit.

## Notes

- Claude Code injects at most 10,000 characters per SessionStart hook command, and truncates the rest to a short preview. A copy above that limit is pointed to rather than printed, as `kotlin-conventions` and `compose-conventions` do; check a copy's size whenever its source grows.
- A verbatim copy is verbatim except for its relative links: rewrite each one to an absolute `https://github.com/cyrillrx/coding-conventions/blob/main/<path>` URL. The installed plugin holds only its own folder, so a relative link points to nothing. A rewritten link widens its table cell: realign any table it sits in, as `conventions/docs-conventions.md` measures alignment.
- Never invent rules not present in the source docs. If a doc is ambiguous, ask rather than guess.
- `plugins/coding-conventions/hooks/comment-reminder.sh` is mechanics, not derived content: it lists the comment lines an edit added and points to §4 of the injected copy without restating it. It still names "§4 Comments" and exempts TODOs, which §4 counts as good comments: when §4 is renumbered, renamed, or changes its good comments, update the script in the same PR. Its test lives in `tests/hooks/`, outside the plugin, so that it is not installed with it.
- If a skill's mechanics need to change (not just its convention content), that is a manual edit; flag it explicitly rather than silently rewriting it here.
