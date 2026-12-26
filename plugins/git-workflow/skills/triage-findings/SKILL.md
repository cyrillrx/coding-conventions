---
name: triage-findings
description: >-
  Turn code review findings into decisions: severity, impact, complexity, then one outcome per finding
  (fix here, follow-up ticket, or no action), each with its rationale, plus the resulting action plan.
  Reads the findings from the conversation, typically right after a code review, and the change itself
  from git; when there are none, or with --review, it runs a fresh review first
  (a code review on code, a prose review on prose). Use when
  findings exist but no decision does, or to review then triage a change. When a reviewer is waiting
  for an answer on an open pull request, use address-review instead.
argument-hint: "[--review] [--prose-review <path>...|none] [--facts-review <path>...|none] [low|medium|high]"
# Local reads only. This skill decides; every call that changes something (creating a follow-up
# ticket, editing a PR description, committing) keeps its permission prompt on purpose.
# `allowed-tools` merely pre-approves, so listing them here would waive the one check that does not
# rely on these instructions being followed.
allowed-tools:
  - Bash(git status:*)
  - Bash(git diff:*)
  - Bash(git log:*)
  - Bash(git branch --show-current:*)
  - Bash(git symbolic-ref:*)
  - Read
  - Grep
  - Glob
  - Edit
  - Write
---

<!--
The triage grid in this skill is derived from collaboration/code-review-triage.md, the review
axes of Step 1 from collaboration/code-review-loop.md (§3), the prose documents' recognition and
routing from collaboration/prose-review.md (§1, §3, §5, §6), and the ticket labels from
collaboration/issue-labels.md, in cyrillrx/coding-conventions. Keep them in sync with /sync-plugins.
-->

**Scope.** This skill decides; it does not correspond. Its findings come from the **conversation**, and the change from the local **git** state. If a reviewer has left comments on an open PR and is waiting on you, that is `/git-workflow:address-review`.

## Context

- Arguments: $ARGUMENTS
- Current branch: !`git branch --show-current`
- Uncommitted changes: !`git status --short`

## Your task

Produce a decision-ready action plan from code review findings. A finding without a decision is not an outcome: every single one leaves this skill with a severity, an impact, a complexity, an effect on simplicity, and a recommendation backed by a rationale.

Follow these steps in order.

### Step 1: Collect the findings from the conversation

The findings are already here. This skill is normally invoked straight after a code review, so read back through the conversation and take them from it:

- a `/code-review` or `/review` run,
- a linter's or a build's output,
- review comments the user pasted in,
- or findings you produced yourself earlier in the session.

If the conversation holds no findings, or `--review` is passed, **review the change first**, on a fresh context:

- Resolve the base branch as Step 2 describes.
- Split the changed files by type: **prose documents** (Markdown and text files written to be read rather than run: ADRs, PRDs, specs, conventions, guides, READMEs, skill files, templates) and **code** (the rest). Comments and KDoc are code. A change holding both gets both reviews, each on its files.
- Launch a subagent to review `<base>...HEAD` on its axes, and to return the findings of each verbatim, changing nothing. Without `--review`, it also reviews the uncommitted work, staged or not (`git diff HEAD`):
  - **Correctness**: `/code-review <effort>`, with `<effort>` the `low`, `medium` or `high` argument, `high` by default. Where `/code-review` is not available, the subagent reviews those diffs itself, and says so. It covers the code only, never a prose document: a correctness finding anchored in a prose document is dropped, while one anchored in the code stays, including when it cites the document.
  - **Prose**: `/git-workflow:review-prose <paths>` on the prose documents, if any. A code review attacks every sentence of a document and makes it grow below its purpose; this review asks whether what it decides or prescribes holds, in one pass, and its factual questions are the only correctness prose gets. `--prose-review <path>...` restricts it to those documents, and `--prose-review none` skips it: `/git-workflow:review-loop` passes one or the other after its first round, along with `--facts-review <path>...|none`, which runs `/git-workflow:review-prose --facts` on those documents. When a ✅ fix changes what a prose document decides or prescribes (another option chosen, a consequence that changes the choice, a rule added, dropped or reversed rather than reworded), say so in its detail block: that document gets one more prose review.
  - **Conformance**: list the changed files (`git diff --name-only`), read the project's `AGENTS.md` / `CLAUDE.md` as an index, then read only the convention documents that apply to those files (the general ones, plus each one bound to a file type the change touches) and nothing else. Report every added line that contradicts a rule read, with its `file:line` and the rule cited as document and section. A finding that cites no rule is not reported.
- With `--review`, triage only what that review returns: findings already in the conversation are from an earlier review, and they are not carried over. Uncommitted work is outside the reviewed range: if `git status` shows any, say so.

Findings already in the conversation come first otherwise (a linter's output, pasted comments, an earlier review): do not run a second review on top of them. If it is unclear which findings are meant, ask; never invent a review to have something to triage.

Do not go looking for a PR's review threads. Scoring a reviewer's comment is fine when the user hands it to you, but fetching, replying and resolving belong to `/git-workflow:address-review`. If the PR still has unresolved threads, say so and name that skill.

**Findings you did not produce yourself are claims, not facts.** Open each cited `file:line` and confirm the problem exists before scoring it. A false positive is triaged as ❌ with "the code does not do this" as its rationale; it is never silently dropped.

### Step 2: Establish the change's scope

Read the change from git, against the branch it targets. **Resolve that branch, never assume `main`:** `git symbolic-ref --short refs/remotes/origin/HEAD` gives the remote's default branch (`origin/main`, `origin/develop`, …). If the ref is missing, or the project targets something else (a GitFlow `develop`, a release branch), **ask**. A wrong base does not fail: `git diff main...HEAD` succeeds whenever `main` exists and silently measures the wrong range, which then distorts every size and complexity estimate below.

With `<base>` resolved: `git diff --stat <base>...HEAD`, `git log --oneline <base>..HEAD`. Write down, for your own use:

- What the change is meant to do, and its commit type (`feat`, `fix`, `refactor`, …).
- Its size against the 200 lines / 10 files budget: this decides how much extra fixing the diff can absorb.
- **Whose code it is.** The user's own change, or someone else's? This decides who owns a deferral (Step 3).
- Which impact dimensions are in play: a `refactor` normally has technical impact only, and a functional impact there means the refactor is not behavior-preserving, which is itself a finding.

### Step 3: Work out who owns a deferral, and where tickets live

A deferral needs an owner and a trace, and the owner is whoever owns the code.

**On the user's own change**: the deferral is theirs to carry, so a 🕐 needs a real ticket. Work out the tracker **before** producing the plan, from what is already available:

- ticket keys in the branch name or the recent history (`git log --oneline -20` and `git branch --show-current`); a `PROJ-123` pattern points at an external tracker keyed that way,
- the project's `CLAUDE.md` / `AGENTS.md` / `CONTRIBUTING.md`, which usually names it.

If it stays ambiguous, **ask**. Never invent a ticket destination, and do not query the forge to find one; that is not this skill's job. A 🕐 with no ticket is a deferral in name only: when the ticket is not going to be opened, plan the fix here instead, or state plainly that nothing will happen.

**On someone else's change**: the decision to defer is not the user's to make and the tracker is not theirs to fill. A 🕐 is *handed over*, not filed: it is raised as a scored comment for the author to decide on, and the thread is the trace. A ticket is only opened if the author asks for it. Do not plan tickets in another author's name; plan the comment instead.

Either way, a 🔴 the change introduces never becomes a follow-up: it is fixed, or it blocks the merge.

### Step 4: Score every finding

Apply the five axes below to each finding, then the decision grid.

**Severity**: the consequence of shipping as is, not how the code looks:

| Level          | Meaning                                                                                          | Blocks the merge? |
|----------------|--------------------------------------------------------------------------------------------------|-------------------|
| 🔴 **Blocker** | Data loss, security hole, crash, or regression on the path the change touches.                   | Yes               |
| 🟠 **Major**   | Wrong behavior in an edge case, broken contract, significant perf cost, untested critical logic. | Negotiable        |
| 🟡 **Minor**   | Maintainability or convention issue: naming, duplication, missing doc. No behavior change.       | No                |
| 🔵 **Nit**     | Pure preference or cosmetics. Never blocking.                                                    | No                |

Not blocking is not the same as not addressed. A finding that stands is fixed here or deferred with a trace, never dropped, because letting maintainability and conventions erode is a decision nobody meant to take. The 🔵 is the only severity that can be dismissed while still standing: for it alone, "not worth its cost" is a sufficient reason. Dismissing anything heavier means contesting the finding itself, not its priority: say so, and score it again. A false positive is not a severity followed by a ❌: invalidating a claim removes its severity.

**Impact**: name the dimensions the finding actually touches, plus one line on who pays:

| Dimension      | Borne by   | Typical symptoms                                                              |
|----------------|------------|-------------------------------------------------------------------------------|
| **Functional** | Users      | Wrong result, crash, data corruption, security, perceived slowness, broken UX |
| **Technical**  | Developers | Maintainability, readability, testability, coupling, debt, build and CI time  |
| **Both**       | Everyone   | A design flaw already visible in behavior today                               |

**Complexity**: two estimates, and one rating that carries them:

| Size  | Estimated effort | Estimated diff                                                    |
|-------|------------------|-------------------------------------------------------------------|
| **S** | Minutes          | A few lines, inside files the change already touches              |
| **M** | Hours            | Tens of lines, or one or two files added                          |
| **L** | A day or more    | Beyond what the change can absorb: many files, a new area, an ADR |

Both estimates cover the test and the verification, not just the edit. When they disagree (a one-line fix sitting behind a day of investigation, a mechanical rename that adds 300 lines in ten minutes), **take the higher of the two as the rating**. The diff says whether the finding fits in this change at all, against the remaining 200 lines / 10 files budget; the effort says whether a deferral is a ticket someone picks up or a PR of its own.

**Recommendation**: exactly three outcomes:

| Outcome          | What it commits us to                                                                               |
|------------------|-----------------------------------------------------------------------------------------------------|
| ✅ **Fix here**  | Addressed in this change. Must state **how**: the approach and the files, concretely enough to act. |
| 🕐 **Follow-up** | Deferred, with an owner and a trace (Step 3). Never a verbal "later".                               |
| ❌ **No action** | Nothing happens, on purpose. The rationale states why.                                              |

❌ is deliberately weak: it spans "this is wrong" through "correct, but not worth its cost", and most of the time it is simply a finding we skip. It is not a verdict on the code and not a refusal; the default reading is "we looked, we decided, we moved on". These are dispositions of a **finding**, not replies to a **person**: they decide what the codebase does, not what a reviewer is told.

**Effect on simplicity**: Once a finding is known to stand, one more question weighs on its outcome: **does the fix make the code simpler?** The grid judges a fix by its size, and size says what a fix costs the review, not what it leaves behind.

| Effect          | Signals | What it changes |
|-----------------|---|---|
| **Simplifies**  | Fewer concepts to hold, less duplication, one way to do each thing, functions with one job, a lighter read (no needless intermediate variable, no mental bookkeeping, names that remove the need for a comment). Often, not always, fewer lines | ✅ even for a 🔵, even past the diff budget: the fix pays down rather than adds |
| **Neutral**     | The code moves but reads the same | The grid applies as is |
| **Complicates** | One more concept, an indirection, a special case, a denser expression, more lines with no gain in clarity | It must be justified: a 🔵 becomes ❌; a 🟡 is a decision for the author, not for the grid (the finding stands, the remedy may cost more than the harm) |

**Fewer lines is evidence, not the test.** A change simplifies the code when a reader holds fewer concepts and does less work to understand it: less duplication, one way to do each thing, functions with one job, intermediate names only where they carry meaning. A shorter version that hides a concept in a dense expression, or merges two responsibilities, does not simplify; an intermediate variable that names a step can.

The effect weighs the remedy, never the scope: a simplifying fix outside the subject of the change is still a 🕐, per the overrides below. For example:

- Two functions sharing the same shape, folded into one helper: simplifies, fewer lines. ✅
- A builder parameter added only to remove a few string replacements in tests: neutral to complicating. ❌
- A test split so each one holds one assertion, for the same cases: complicates, more lines. ❌
- A constant named in a test whose name already says what the value means: complicates. ❌

**Default decision grid:**

| Severity   | Complexity S                         | Complexity M  | Complexity L                                            |
|------------|--------------------------------------|---------------|---------------------------------------------------------|
| 🔴 Blocker | ✅ Fix here                          | ✅ Fix here   | ✅ Minimal fix here **+** dedicated PR for the real fix |
| 🟠 Major   | ✅ Fix here                          | ✅ Fix here   | 🕐 Follow-up, explicitly agreed with the reviewer       |
| 🟡 Minor   | ✅ Fix here (leave it cleaner, 🏕)    | 🕐 Follow-up  | 🕐 Follow-up                                            |
| 🔵 Nit     | ✅ Fix here if the diff budget holds | ❌ No action  | ❌ No action                                            |

The grid and the overrides cover the common cases, not every case. A finding that falls outside them still gets a decision and a rationale: the five axes apply, and the judgement belongs to whoever owns the code. This is a shared default, not an exhaustive rulebook.

The effect on simplicity adjusts the grid, as above. Overrides, which win over the grid:

- **Out of the change's scope** → 🕐 when it stands, ❌ when it is not worth a trace. The one exception is a 🏕 cleanup (a couple of lines with no behavior change, in a file the change already touches), which may be ✅, in its own commit. Growing the diff past 200 lines / 10 files costs the review more than the fix is worth.
- **Pre-existing, not introduced here** → 🕐 by default, whatever its severity.
- **Wrong (the code already handles it, or does not do what it claims) or speculative** → ❌.
- **Already tracked by an open ticket** → 🕐 pointing at that ticket. No second ticket is opened: the existing one is the trace. A ❌ would read as "nothing will happen" when the work is planned.
- **On a prose document, a finding that changes none of its `review-prose` answers** → ❌, whatever its source, except a conformance finding, which is scored on the rule it cites. When it is about a behavior, it is a finding on the code that implements it: anchor it there and score it again.
- **A preference the user cannot justify to themselves** → ❌. But a reviewer's request that merely *arrives* without a stated reason is not a ❌: ask for the reason, then score the answer. Reviewers owe a justification; that duty is not a licence to dismiss them when they forget it.

Whatever the grid or an override gives, the recommendation is judged on the finding alone:

- **The state of a review loop is not a reason.** A recommendation never depends on whether it lets `/git-workflow:review-loop` converge or close. Convergence is an outcome of the triage, not a criterion of it.
- **A test that records a behavior does not justify it.** A ❌ that rests on "it is deliberate" traces the decision to a spec, an ADR or a commit message. Without such a trace, score the finding as if the behavior were unspecified: the test may only have recorded a side effect nobody decided.
- **Recommend the option you rate best.** When the rationale presents an alternative and calls it better, the recommendation is that alternative. Its cost goes into the complexity score, and from there into ✅ or 🕐. A ❌ whose own rationale calls the fix better is a contradiction, not a decision: check every ❌ for it before presenting the plan.

When the emoji conventions are in use, read them as **intent only**: what the reviewer expects. A 🔧 can be factually wrong (→ ❌), a 💭 can uncover a real crash (→ 🔴 ✅), and a comment with no emoji is scored exactly the same way. The emoji never sets severity and never sets the outcome.

### Step 5: Present the plan, then stop

Output these three parts, and **change nothing in this step**.

**1. Summary table** (one row per finding, none omitted, ordered by severity then complexity):

| #   | Finding                                  | Severity | Impact                 | Complexity | Simplicity | Recommendation |
|-----|------------------------------------------|----------|------------------------|------------|------------|----------------|
| F1  | `SpellRepository.kt:42`: unbounded cache | 🟠 Major | Functional + technical | M          | Neutral    | ✅ Fix here    |

**2. Detail block per finding**, carrying the rationale of the decision:

```markdown
### F1. `SpellRepository.kt:42`: unbounded cache growth

- **Severity**: 🟠 Major. The map never evicts, so a long session ends in an OOM
- **Impact**: functional + technical. Users hit a crash; the cache is also untestable as written
- **Complexity**: M. Hours for the eviction policy and its test, tens of lines across the two files the change already touches
- **Simplicity**: neutral. The map gains a bound; its callers hold no new concept
- **Recommendation**: ✅ Fix here. Cap the map at 100 entries with an LRU eviction
- **Rationale**: introduced by this change, user-visible failure mode, and the fix stays inside the current diff. Deferring it would ship a known crash.
```

The rationale explains the **trade-off** (why the other two outcomes were rejected), not the finding again.

**3. Action plan**, grouped by outcome:

- **✅ To fix here**: the edits, in the order they will be applied, with the files each one touches.
- **🕐 To defer**: on the user's own change, for each, the ticket ready to submit (title, body with context, `file:line`, why it is deferred, link to the PR) and the tracker it goes to, or the number of the open ticket that already tracks it. On a GitHub tracker, the ticket also carries its three labels from the scores above: `severity:*`, `impact:*` and `complexity:*`. On someone else's change: the scored comment to leave, and the note that the ticket is the author's call.
- **❌ No action**: one line each with its reason.

The summary table numbers the findings F1..Fn, and that number is a finding's only identifier. The detail blocks and the action plan refer to a finding by it, and nothing in the output starts a second numbered list: each line of the plan is a bullet led by the findings it addresses (`- F1, F4: cap the cache at 100 entries, in SpellRepository.kt`). The `F` keeps a finding apart from an issue number such as `#142`. An answer such as "F1 ok, F2 no" then has only one list it can mean.

End your turn with a question such as "Shall I apply this plan?". Wait for the user to approve, adjust, or override: the recommendations are proposals, and the person who owns the code decides.

### Step 6: Execute after approval

Once approved, in this order:

1. **Apply the ✅ fixes.** Verify the project still builds and tests still pass where a command exists.
2. **Open the new 🕐 tickets**: a 🕐 pointing at an open ticket opens nothing. Only for the user's own change, only in the tracker identified at Step 3, and only after showing the final title and body. This skill holds no forge permissions by design, so `gh issue create` (or whatever the project's tracker needs) is prompted every time. That prompt is the feature, not the friction. **Never open a ticket in another author's name.** On GitHub, pass the three labels with `--label`; check first with `gh label list --limit 500` that the repository defines them, and create any that is missing; the set and its colours are in [Issue Labels](https://github.com/cyrillrx/coding-conventions/blob/main/collaboration/issue-labels.md#4-setting-up-a-repository). Both calls are prompted too.
3. **Reference the follow-ups in the PR description**: append or update the `## 🔁 Follow-ups` section (the heading the PR template ships; match it exactly rather than adding a second one):

   ```markdown
   ## 🔁 Follow-ups

   - [#142](https://github.com/org/repo/issues/142): 🟠 cache has no eviction policy (deferred: needs an ADR on cache sizing)
   - PROJ-318: 🟡 extract the pagination logic shared with `SpellListScreen`
   ```

   Read the current body first, splice the section in, and write it back; never overwrite a description you have not read. Like the ticket creation, this call is prompted.

4. **Anchor deferred findings in the code** when they belong to a specific place: a `TODO(#142):` naming the ticket.

### Step 7: Commit only on explicit approval

**Never run `git add`, `git commit`, or `git push` without explicit user approval**; they are absent from `allowed-tools` for that reason. Summarise what changed, then ask:

> "May I commit and push these changes? Branch: `<branch>`, suggested commit message: `<conventional-commit-message>`"

The commit message follows Conventional Commits and carries **no AI attribution**: no `Co-Authored-By` for AI assistants, no `🤖 Generated with` footer. If the project provides a `/commit` skill, use it to split the fixes into atomic commits.

The one exception is a round run by `/git-workflow:review-loop`: invoking that skill is the approval for its local commits, and it pushes once, at the end. Follow its steps instead of this one, and instead of Step 5's closing question: the loop's Step 3 decides when a round waits for the author.

## Rules

- Every finding gets a decision. "Worth considering" is not a decision.
- Nothing is silently dropped: a finding we skip appears in the table as ❌ with its reason.
- Severity is about consequences, not taste.
- Fewer lines is evidence of a simpler fix, not its test.
- A recommendation rests on the finding's merits, never on what it does to a review loop.
- A deferral is owned by whoever owns the code. Never file a ticket in someone else's name unasked.
- Never widen the diff beyond what the change is about; that is what 🕐 is for.
- The plan comes before any change, always.
