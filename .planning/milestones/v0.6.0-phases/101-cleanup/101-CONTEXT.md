# Phase 101: Cleanup - Context

**Gathered:** 2026-11-30
**Status:** Ready for planning
**Mode:** Autonomous run.

<domain>
## Phase Boundary

The milestone's own code is clean, its hot paths are lean, and the release scripts work.
Requirement: CLEAN-04.

</domain>

<decisions>
## Implementation Decisions

### Scope (CLAUDE.md GSD Workflow + PROJECT.md "No refactors during cleanup phases")
- Remove unused variables/definitions and unify duplication **this milestone introduced**
  (Phases 94-100). Code that predates the milestone is not refactored.
- Hot paths: the overlay presence/drain tick, the stack counter update, the CDM item walk, the potion
  re-pick — no per-frame allocation, dirty checks where a value did not change, no redundant work.
- `stylua .` from the repo root; `git ls-files --eol` shows every touched file kept its endings; no
  file turned binary (stylua CRCRLF trap on comments inside expressions).
- Release scripts reviewed: `scripts/install.ps1` deploys the new textures and files from the TOC;
  `.pkgmeta` packages them and still ignores `tools/`, `Media/Source`, `.planning`, `docs`;
  `scripts/png2blp.js` regenerates with `git status --short Media/` empty;
  `node scripts/aura-read-gate.js`, `node scripts/migrate-dryrun.js --selftest`,
  `node scripts/reminders-doc-check.js` all pass.
- `tools/TBTProbe/` stays out of the TOC load list and the package. The probe itself can stay in the
  repo (one probe only rule).

### Claude's Discretion
- Order of the sweep.

</decisions>

<code_context>
## Existing Code Insights

Every file touched by Phases 94-100 (see their SUMMARY files).

</code_context>

<specifics>
## Specific Ideas

- After every commit the project asks for a performance and cleanup review (CLAUDE.md).

</specifics>

<deferred>
## Deferred Ideas

None.

</deferred>
