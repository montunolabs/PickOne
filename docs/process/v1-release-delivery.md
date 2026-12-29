# V1 release delivery mode

## Status

Accepted — `2026-11-17`. The Product Owner delegated the v1.0 scope cut and
its delivery to the Technical Lead and authorized merges to `develop` on green
CI without prior physical validation.

Until v1.0 is on TestFlight, this document **takes precedence** over any
conflicting gate in
[issue-driven delivery](issue-driven-delivery.md), the
[agent delivery model](agent-delivery-model.md), milestone documents, and the
M9 Home contract. Everything it does not mention still applies, including the
[GitHub App identity](github-app-authentication.md) and
[repository verification](repository-verification.md).

## Why

PickOne stalled for six weeks on a per-PR physical-validation gate that only
one person could clear, while no distributable build existed. The process was
sized for a team; the project has one Product Owner and agents. The goal now
is a shipped v1.0, validated on real builds rather than PR by PR.

PickOne is a personal project with no testers: the Product Owner is the only
pre-launch user, TestFlight is internal only, and real users arrive through the
App Store.

## V1.0 scope

**In:** iPhone; movies; availability in the viewer's country; English and Spanish; onboarding,
Home with three recommendations, Pick, per-card feedback, Movie Detail,
Search, Discover, Watchlist, My movies, Settings; a release-date preference for
Home; a "watch on <service>" handoff after a Pick; release assets, privacy
policy, Archive, and TestFlight.

**Out (deferred, not rejected):** iPad support and its M9 quality bar;
M9 Home PR4's acceptance matrix; Pilot insights outside Debug builds; TV series; any LLM, backend, account, or remote
analytics; further persistence hardening.

M9 Home closes at PR3 (#71). Issues #57, #64 and #65 are closed against this
decision instead of the original acceptance matrix.

## Ordered steps

1. Green baseline on the current Xcode: UI journeys, simulator names in
   `Makefile` and CI, the release-year inconsistency, UI smoke in the PR gate.
   UI journeys left the PR gate on `2026-12-28`; see [Merge gate](#merge-gate).
2. Scope cut: iPhone-only target, Similar movies hidden, Pilot insights
   Debug-only. The Discover tab was cut here and restored on `2026-12-26`;
   Similar movies was restored on `2026-12-29` with a better source.
3. Complete English/Spanish localization.
4. "Watch on <service>" handoff after Pick.
5. Product Owner check on their own iPhone of the merged steps 1–4. Release
   readiness does not start without their OK.
6. Release readiness: icon, privacy policy, version `1.0.0`, Archive,
   TestFlight.
7. One to two weeks of the Product Owner's own use on the TestFlight build,
   then App Store submission.

## Merge gate

- One PR per step or coherent sub-step, from `develop`, as `Cesar-IA-Agent`.
- Merge when required CI is green on the final SHA **and** the Technical Lead
  has exercised the change in the simulator and recorded what was checked in
  the PR.
- Required PR CI is secrets, formatting, lint, and unit tests. Static analysis
  and the Release build run after the merge, and UI journeys run on weekdays.
  Before handoff, run `make verify` and the affected UI journeys locally.
- Before every TestFlight or App Store build, the `iOS` workflow, with all its
  steps, and `iOS UI journeys` must be green on the exact commit being archived.
- No per-PR physical validation, versioned device guide, or separate issue is
  required. An issue is optional and used only when it helps track work.
- The Product Owner validates in batches on the TestFlight build. Findings
  become follow-up PRs; they do not reopen merged ones.
- A failing check is never bypassed, and hooks are never skipped.

## Documentation

Keep `PRODUCT.md` and `ENGINEERING.md` true. Write an ADR only for a decision
that is expensive to reverse. Do not add milestone specifications, validation
guides, or closure records for v1 steps; the PR description is the record.

## Still the Product Owner's

Apple Developer account, signing credentials and App Store Connect; the final
product name; anything that changes what PickOne is for. The Technical Lead
decides how and in what order v1.0 is reached.
