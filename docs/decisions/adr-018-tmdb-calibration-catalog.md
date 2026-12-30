# ADR-018 — Calibration Catalog Built from TMDB

## Status

Accepted — Product Owner, 2026-12-28. Replaces the remote source, publication
governance, and AWS infrastructure of ADR-013. Its deadline, fallback order,
validation, and snapshot freeze still apply.

## Context

Every viewer rated the same 21 movies in the same order, and `Repeat
calibration` asked for them again. ADR-013 allowed a hosted JSON file to replace
the list, but it was never deployed and each country would have needed its own
manually maintained file.

## Decision

- PickOne builds the catalog from TMDB when a calibration needs one. The Product
  Owner approves the selection rules, not each title.
- The catalog has 21 slots (12 primary, 3 reserve, 6 optional extension). Each
  slot asks for a genre, a movie age, and a language. `CalibrationSlot.ordered`
  is the only definition.
- Five slots ask for movies from the last two years, the period Home recommends
  from by default.
- TMDB orders each slot by vote count, limited to movies released in the
  viewer's region. One of the six best-known unrated movies is chosen at random.
- A movie or franchise appears once. Only the first slot accepts superheroes.
  Animation has its own slot and is excluded from the others.
- Movies with a reaction are not asked again unless a slot has nothing else.
- The local-language slots use the region's main language, according to the
  system's language data. The international slots use languages other than
  it and English.
- A slot with fewer than six movies released in the region is completed with
  movies released anywhere and then, for the local language, in any language.
  On 2026-12-29, 37 of the 137 supported countries needed it in some slot.
- Titles use the app language, English or Spanish.
- The result uses the existing document schema with the ID `tmdb-calibration`.
  Its version identifies the rules, so it rises when they change.
- Order of sources: TMDB within two seconds, the last built catalog, the bundled
  catalog. Any failed request rejects the whole attempt.

## Consequences

- Two viewers, or two calibrations, rate different movies. The reactions stay
  comparable because the engine reads genre, decade, and similarity.
- A build makes 21 discovery requests and at least 21 detail requests, because
  only the detail names the franchise and the English title.
- A fallback catalog can repeat movies the viewer has already rated.
- TMDB votes are worldwide. The region only removes movies not released there.
- The bundled catalog serves every country. In English it shows the English
  titles it already contains.
- UI tests use the bundled catalog.
