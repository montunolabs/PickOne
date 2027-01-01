# ADR-017 — Regional Streaming Service Catalog

## Status

Accepted — Product Owner, 2026-12-28. Countries other than Spain opened on
2026-12-29, and free services accepted on 2027-01-01.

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
  A new viewer gets the country of their App Store account, read on the device
  with StoreKit's `Storefront`. If it does not answer in two seconds or is not
  supported, they get the iPhone's region, or Spain. The iPhone's region alone
  proposed the United States to a viewer with Spanish services (2027-01-02).
- The onboarding draft stores its region in an optional field; drafts saved
  earlier have none and mean Spain. The schema version is unchanged.
- TMDB does not say whether a provider is a subscription. PickOne excludes
  stores by ID, and add-on channels and ad variants by name. Free services are
  known by ID too, to mark them in the list and keep them out of the first eight.
  The IDs were measured in every country: services that sold, rented, or showed
  for free at least 20 of 2,836 movies and included none in a subscription. A
  second measurement over 1,874 movies separated the free ones.
- Rakuten TV counts as a store everywhere, and Plex in the United States and
  Canada, although both show free movies. Discover does not tie a provider to its
  kind of offer, so a selected store fills the candidates with movies that need a
  payment: with Netflix and Rakuten TV in Spain only 18 of 60 were watchable, and
  with Plex in the United States 1 of 60. Detail still says when they show a movie
  for free.
- Each region has its own cache file, fresh for seven days. Order of sources:
  fresh cache, network, older cache, bundled services. The cache keeps the raw
  list, so new filter rules apply to it.
- The profile stores the selected services' name, logo, and order next to their
  IDs. The field is optional: profiles saved earlier contain only the four
  original IDs and resolve to the bundled services. The schema version is
  unchanged.
- Eligibility requires a selected provider in the movie-level `flatrate`, `free`,
  or `ads` entries. Discover asks for the same three kinds.

## Consequences

- A store that TMDB adds later can appear in the list until PickOne excludes it.
  It cannot cause a wrong recommendation, because renting and selling are not
  accepted as evidence.
- PickOne can open only some services. For the others, the Home button opens and
  names the movie's TMDB page.
- Only Spain has bundled services, so elsewhere the first onboarding needs a
  connection. Spain and the United States have their own first eight services;
  other countries show the worldwide ones and then follow TMDB's priority.
- An earlier build cannot read a profile that selects a service outside the
  original four, or another country.
