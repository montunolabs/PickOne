# ADR-020 — Mood for Tonight

## Status

Accepted on 2027-01-01 by the Product Owner.

It extends [ADR-014](adr-014-bounded-recommendation-suppression-and-recovery.md)
and [ADR-019](adr-019-genre-and-theme-taste-engine.md). Without a mood, both stay
exactly as they are.

## Context

Home recommends from the viewer's taste, which does not say what they feel like
tonight. [`PRODUCT.md`](../../PRODUCT.md) lists the seven choices and what each
one accepts.

## Decision

**Lifetime.** `TonightMoodRepository` stores the mood with the time it was chosen.
It ends at the next 5:00 in local time. It is not part of the viewer profile.

**Cycle.** The mood belongs to the cycle signature, so choosing one generates a
new set and keeps the history of shown movies. Without a mood the field is
omitted, which keeps the signatures of existing sets.

**Filter.** The mood narrows the catalog queries, and the domain checks every
candidate again: Discover, Watchlist, and retained movies. For "Short" the domain
reads the running time of each eligible movie. In a check of 86 Netflix results
for Spain, 12 were not under 100 minutes, although the catalog filter asked for it.

**Taste.** The genres a mood asks for do not count as rejected or unproven that
night. Other audience-defining genres still do. A movie that fits the mood but
has no taste reason and no high rating says "Fits what you want tonight".

**Wider search.** When fewer than three movies never shown before fit within the
release window, the search runs once more without it ("New releases": 6 months,
then 12). Only this second search may repeat movies already shown. The saved set
records that it was widened: Home explains it, and keeps its older movies.

## Consequences

- A mood can need two searches, so it can take longer than a normal set.
- "Short" adds one detail request per eligible movie. Detail is cached and the
  chosen movies need it anyway.
- A saved set that uses the new reason cannot be read by version 1.0. The app
  then generates a new one.
