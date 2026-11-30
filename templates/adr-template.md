<!--
Copy this file to the project's docs/adr/ as adr-NNN-kebab-case-title.md, then delete every comment.
An ADR records a decision and the reasoning behind it. It is written before the implementation, not after.
See collaboration/git-and-collaboration.md §9 for when an ADR is required.
-->

# ADR-NNN: <the decision, in a few words>

**Status**: Proposed  
**Date**: YYYY-MM-DD  
**Context**: <the moment this is being decided, e.g. "Phase 5: character sheets, before implementation">

<!-- Status: Proposed while under discussion, Accepted once agreed, Implemented once its implementation is merged, Superseded by ADR-NNN when replaced, Deprecated when the decision no longer applies. Edit the decision in place until it is implemented; after that, keep the original document and never rewrite history to hide a reversal. End every line of the header but the last with two spaces, a Markdown line break. -->

## Decision

<!-- State what is decided, in the present tense, as if it were already true: "Character is renamed to X. There is no separate Y subtype." Not "we should" or "we will". A reader who stops here must know exactly what changed. Include the concrete shape (class names, field names, file layout, code fences, tables), whatever makes the decision unambiguous. -->

## Context

<!-- What made this decision necessary, and what constrained it. The problem, the forces at play, what already existed. Enough that someone arriving in a year understands why the question was even open. If the decision resolves specific questions, list them; numbered questions here pair well with a rationale section each. -->

## Rationale

<!-- Why this option and not another. One section per reason when a decision has several independent ones: the existing ADRs use headings like "Why no Npc subtype" or "Why the table is renamed too", which read better than a flat list. Back the reasoning with facts: a constraint, a measurement, a documented behaviour. Not preference. -->

## Consequences

<!-- What follows from the decision, including the parts that hurt: migrations to write, data that will not survive, code that has to be touched, behaviour that changes for users. Name the files and the mechanisms where it is concrete. A consequence a reviewer discovers in the diff instead of here is a gap in the ADR. -->

## Alternatives considered

<!-- Every option that was seriously on the table, each with the reason it lost. One line per option is often enough. Format: **<Option>**. Rejected: <reason>. An empty section means no alternative was considered, which is itself worth knowing. -->

**<Option A>**. Rejected: <why>.

**<Option B>**. Rejected: <why>.
