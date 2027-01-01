# PickOne Product Roadmap

The canonical definition of the product and its accepted behavioral decisions
live in [`PRODUCT.md`](../../PRODUCT.md). This roadmap tracks delivery only and
must not redefine that product.

Pending product and engineering recommendations are tracked in
[Product & Engineering Improvement Backlog](improvement-backlog.md).

Product decisions and delegated implementation follow the
[Product-Led Agent Delivery Model](../process/agent-delivery-model.md).

## Status

Current Phase:
V1.0 release — see [V1 release delivery](../process/v1-release-delivery.md)

Status:
In Progress

Next version: [Version 1.1](version-1.1.md)

## Phase 1 — Application Foundation & Feature Prototype

Status: Complete

### Milestone 0

Foundation

### Milestone 1

Discovery & Detail

### Milestone 2

Watchlist & Search

### Milestone 3

Conversational Recommendations

### Milestone 3.1

Recommendation Enrichment

### Milestone 3.2

Ask UX Polish

## Phase 2 — Product Strategy & Technical Readiness

Status:
Complete

### Epic 2.1

Recommendation Strategy

Status:
Completed

Purpose:

Define how PickOne should think before introducing AI infrastructure.

Outcome:

Recommendation Strategy v1 accepted.

### Milestone 3.3

Repository & Pilot Release Health

Status:
Complete — Basic Two-Device Pilot Passed

Purpose:

Establish reproducible builds, a green full test suite, release-bundle hygiene,
and a reliable two-device pilot before starting the Decision Product MVP.

### Milestone 3.4

[Swift 6 Concurrency Migration](../milestones/milestone-3.4-swift-6-concurrency.md)

Status:
Complete — merged in PR #13

Purpose:

Move the project to Swift 6 strict concurrency before backend and provider work
adds more asynchronous complexity. This milestone must not change product
behavior.

### SPIKE-001

[TMDB Spain Streaming Availability](../research/tmdb-es-streaming-availability-findings.md)

Status:
Complete — documented in PR #15

Purpose:

Validate whether TMDB can support Spain-specific, exact-provider subscription
eligibility for the first pilot.

Outcome:

Viable for the pilot with exact-provider movie-level verification and explicit
trust restrictions.

## Phase 3 — Decision Product MVP

### Milestone 4

[Availability Foundation](../milestones/milestone-4-availability-foundation.md)

Status:
Complete — implementation merged in PR #16 and targeted iPhone validation
passed

Purpose:

Add the allowlisted Spain providers, exact movie-level eligibility
verification, freshness handling, direct Movie Detail presentation,
attribution, and the secondary fallback watch-page handoff.

### Milestone 5

[Viewer Profile & Onboarding](../milestones/milestone-5-viewer-profile-onboarding.md)

Status:
Complete — implementation in PR #20, automatic completion correction merged
from PR #21, and physical iPhone validation passed

Purpose:

Collect the supported services and title-based taste calibration, then persist
one editable local profile per installation. The pilot fixes the region to
Spain and maps the Product Owner's known plan entitlements internally rather
than exposing country or plan-variant selectors. Calibration includes positive,
neutral, and negative watched reactions, uses localized recognition metadata,
and derives confidence from stored reactions rather than persisting a counter.
After the last valid onboarding action, PickOne persists the completed profile
and enters the application automatically; only the low-signal choice between
`Rate more movies` and `Continue` requires an explicit decision.

### Milestone 6

[Three for Tonight](../milestones/milestone-6-three-for-tonight.md)

Status:
Complete — implementation and documentary closure merged in PR #31

Purpose:

Define and implement TMDB candidate generation, the first deterministic
decision engine, a persistent three-title Home set, honest smaller sets,
reasons, and explicit refresh. Discover results remain candidates until
Milestone 4 verification proves exact movie-level eligibility. Previously seen
exclusion combines informative calibration reactions with the independent
Watchlist watched state.

Delivery is split into dependency-ordered PRs for the pure P1 score, pure
selection and explanations, TMDB Discover recall, trusted input assembly,
Decision Set persistence, asynchronous orchestration, and the Home experience.
The application remains one physical target while the Decision Engine is kept
as an explicit internal boundary.

The closure correction narrows visible positive anchors to current `Love it`
or `Like it` reactions with at least one shared genre and genre Jaccard of at
least `1/3`. Era may reinforce but never establish the explanation, and visible
copy enumerates only the actual structured shared signals. P1 scoring is
unchanged.

### Utility Checkpoint after Milestone 6

Status:
Complete — functional checkpoint passed and Milestone 7 direction accepted

Purpose:

The Product Owner uses the complete onboarding, availability, and Three for
Tonight flow on the physical pilot iPhone during real household movie
decisions. The checkpoint evaluates whether:

- the recommendations make sense for the Product Owner
- the reported Spanish subscription availability is correct
- the experience helps reach a confident choice quickly

This is a lightweight household validation, not external user research or an
analytics implementation. The Product Owner's device validation confirmed the
flow and identified the explanation-strength correction plus continuous taste
learning as the correct next investment. The enriched household utility
checkpoint was repeated and approved after Milestone 7.

### Milestone 7

[Continuous Taste Learning](../milestones/milestone-7-continuous-taste-learning.md)

Status:
Complete — corrective P0 validation and household utility checkpoint passed;
closure delivered by PR #49

Purpose:

Unify watched facts, Movie reactions, `Not interested`, and future Watchlist
intent in one recoverable local state. Allow feedback from Movie Detail,
recommendation cards, and the accepted `My movies` history; recalculate Taste
Profile while retaining unaffected credible cards; separate complete diagnostic
history from bounded recent suppression; recover deterministically through
progressive recall; and load versioned remote calibration catalogs with cached
and bundled fallback plus exact-flow snapshot freezing.

Milestone 7 does not add `Watch this`, `Not tonight`, rewatch intent, AI,
accounts, analytics, or a physical module. The original implementation merged
through PR #43 on `2026-08-31`. Final device validation then exposed a P0 state
where permanent shown-history exclusion exhausted Home and neither refresh nor
preference reset recovered it.

The correction is specified in
[Milestone 7 P0 — Home Exhaustion Recovery](../milestones/milestone-7-p0-home-exhaustion-recovery.md)
and ADR-014. Corrective D0 plus P0-1 through P0-4 must merge sequentially. The
last slice installs over the preserved blocked pilot state and owns the new M7
closure record. Exhaustion suppresses unchanged retries for 24 hours rather
than permanently, and closure records request count plus observed latency from
a real twenty-page expansion on the physical iPhone. D0 and P0-1 through P0-3
are merged as PRs #44 and #46–#48; PR #49 delivers P0-4 integration and closure.
The Technical Lead accepted the implementation and its `5.683 s` full
twenty-page coordinator measurement on `2026-09-06`. On `2026-09-07`, the
Product Owner validated the retained installation, Home recovery, stable
single-card replacement, `My movies`, Watchlist, and Search; accepted the
extreme wait; and approved the household utility checkpoint.

### Utility Checkpoint after Milestone 7

Status:
Approved — `2026-09-07`

Purpose:

Repeat real household movie decisions after continuous taste learning is
active. Confirm that enriched current reactions improve the usefulness of the
three recommendations, availability remains credible for the household's
Spanish services, explanations remain readable, and the flow still supports a
confident choice quickly. This is qualitative product evidence, not analytics,
and cannot be inferred from automated tests.

The retained-installation validation confirmed that the corrected Home remains
recoverable during normal feedback and that the enriched experience is useful
enough to proceed to the next product-definition cycle.

### Milestone 8

Local Pilot Measurement

Status:
Complete — Product Owner accepted closure on `2026-10-03`; PRs #51–#53 merged, PR4 closure recorded in #54.
[Integration evidence](../engineering/validation/pilot-integration.md) records
controlled upgrade validation separately from reported clean-install success on
iPhone 18 Pro. The previous household installation is unavailable. Pending
physical checks were reported successful in aggregate on `2026-10-03`;
technical approval and green CI cover `f85804f`. César subsequently accepted M8
closure with the controlled-upgrade evidence and inaccessible-installation
limitation documented. PR #54's final documentation SHA passed CI before merge.

Purpose:

Add explicit Pick, bounded recommendation sessions, later non-blocking viewing
confirmation, durable PickOne viewing provenance, and the minimum privacy-safe
local measurement needed to evaluate decision utility.

Delivery:

1. Pick and session vertical slice.
2. Viewing confirmation and durable `My movies` provenance.
3. Local `Pilot insights`, export, retention, and measurement-only deletion.
4. Upgrade integration, physical validation, and documentary closure.

The milestone measures the funnel from Pick to confirmed viewing and optional
satisfaction. It localizes every affected surface in English and Spanish while
keeping all measurement on-device. Trailers, whole-app localization, coach
marks, visual long-search feedback, incorrect-availability feedback, and
remote analytics remain outside Milestone 8.

The Product Owner and Technical Lead accepted
[the executable specification](../milestones/milestone-8-pilot-measurement.md)
and
[ADR-015](../decisions/adr-015-local-decision-measurement-and-provenance.md) on
`2026-09-14`. D0 and PR1–PR4 are merged. Technical review and green CI were
merge gates, and final milestone acceptance was given on `2026-10-03`.

### Milestone 9

Whole-App Localization & Visual Improvement

Status:
Closed at Home PR3 (#71, merged `2026-11-17`). The remaining M9 scope is
superseded by [V1 release delivery](../process/v1-release-delivery.md); the
text below is historical. Feedback and Pick behavior accepted on `2026-10-05`; Product
has approved the Home v2 visual direction and
[Design handoff](https://github.com/montunolabs/PickOne/issues/57#issuecomment-5992956491).
The [Home-only executable specification](../milestones/milestone-9-home-implementation.md)
is accepted and Home Engineering Ready after its documentation PR merged. The
whole of M9 is neither Product Ready nor Engineering Ready.

Purpose:

Complete English/Spanish localization beyond the M8 surfaces and address
evidence-backed visual improvements. The accepted
[feedback contract](../../PRODUCT.md#5-movie-state-and-feedback),
[Detail state contract](../../PRODUCT.md#6-movie-detail), and
[compact Pick control](../../PRODUCT.md#pick-and-decision-sessions) constrain
future design without approving Home or Detail layouts. The existing Home
feedback menu remains; the permanent Detail reaction strip and the icon-only
Pick proposal with its coach mark are superseded. Visual long-search feedback
still requires evidence of a waiting-state problem. The Product Owner also
reports selection-notice layout shifts and abrupt transitions; their design
and fixes belong here, outside M8 PR4. The
[Home implementation and acceptance issue](https://github.com/montunolabs/PickOne/issues/57)
remains open for implementation and physical acceptance. Home implementation includes
an explicit ES/EN movie-metadata projection and persisted-set recovery slice;
Spain availability and the decision history remain independent of language.
Detail's visual redesign is not a dependency for Home.

## Deferred Intelligence Infrastructure

AI provider integration, backend infrastructure, and generalized
multi-provider abstractions remain deferred until the deterministic decision
experience demonstrates a product need they can solve.

## Guiding Principle

Product decisions come before infrastructure.

The recommendation engine should evolve from product strategy, never the other way around.
