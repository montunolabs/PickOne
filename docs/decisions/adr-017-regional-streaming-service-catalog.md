# ADR-017 — Regional Streaming Service Catalog

## Status

Accepted — Product Owner, 2026-12-28. Countries other than Spain opened on
2026-12-29.

## Context

PickOne offered four services fixed in code. Viewers with other subscriptions
could not use it, and a new service needed an app release. PickOne is meant to
work in any country later, and provider IDs differ between countries: Prime
Video is `119` in Spain and `9` in the United States.

## Decision

- The services a viewer can select come from TMDB's movie provider list for the
  viewer's region. `StreamingServiceRemoteSource` takes a region, so a file
  hosted per country can replace TMDB without changing Domain or Presentation.
- The region comes from the viewer profile. A future account only has to supply
  that region. PickOne has no user concept yet, and this decision adds none.
- `ViewingRegion.supported` is the only list of accepted countries: the 139 of
  TMDB's provider regions without Fiji and Guadeloupe, which have no services.
  A new viewer gets the iPhone's region, or Spain if it is not supported.
- The onboarding draft stores its region in an optional field; drafts saved
  earlier have none and mean Spain. The schema version is unchanged.
- TMDB does not say whether a provider is a subscription. PickOne excludes
  stores and free services by ID, and add-on channels and ad variants by name.
  The IDs were measured in every country: a service is excluded when it sold,
  rented, or showed for free at least 20 of 2,836 movies and included none in a
  subscription.
- Each region has its own cache file, fresh for seven days. Order of sources:
  fresh cache, network, older cache, bundled services. The cache keeps the raw
  list, so new filter rules apply to it.
- The profile stores the selected services' name, logo, and order next to their
  IDs. The field is optional: profiles saved earlier contain only the four
  original IDs and resolve to the bundled services. The schema version is
  unchanged.
- Eligibility still requires a selected provider in the movie-level `flatrate`
  entries (ADR-009).

## Consequences

- A store that TMDB adds later can appear in the list until PickOne excludes it.
  It cannot cause a wrong recommendation, because it has no `flatrate` movies.
- PickOne can open only some services. For the others, the Home button opens and
  names the movie's TMDB page.
- Only Spain has bundled services, so elsewhere the first onboarding needs a
  connection. Spain and the United States have their own first eight services;
  other countries show the worldwide ones and then follow TMDB's priority.
- An earlier build cannot read a profile that selects a service outside the
  original four, or another country.
