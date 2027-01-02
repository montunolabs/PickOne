# Version 1.1

Status: Accepted — Product Owner, 2027-01-01.
Last review: 2027-01-02.

What version 1.1 should contain, in order, and what waits for later. Accepted
behavior belongs in [`PRODUCT.md`](../../PRODUCT.md); each feature updates it in
its own pull request.

Goal: more movies the viewer can really watch tonight, and less doubt when
choosing one of the three.

## Included

| # | Feature | Status |
| --- | --- | --- |
| 1 | Free services | Merged, [PR #103](https://github.com/montunolabs/PickOne/pull/103) |
| 2 | Quick context for tonight | Merged, [PR #105](https://github.com/montunolabs/PickOne/pull/105) |
| 3 | Trailers in Movie Detail | Merged, [PR #107](https://github.com/montunolabs/PickOne/pull/107) |
| 4 | Availability in other countries | Merged, [PR #108](https://github.com/montunolabs/PickOne/pull/108) |
| 5 | iPhone Duo | In progress |
| 6 | Small fixes | In progress |

### 1. Free services

The viewer can select free services such as RTVE or Pluto TV, and Detail says
when a movie is free somewhere else.

Done when: a viewer with only free services gets recommendations, and no movie
that needs a payment appears in Home.

### 2. Quick context for tonight

One tap on Home adapts the three movies to the moment: something light, make me
laugh, something intense, under 100 minutes. It changes only the current
session, never the saved taste.

Done when: each choice gives movies that fit it, one tap removes it, and Home
says so when there are not enough movies.

To decide: which choices to offer, and where they go without crowding Home.

### 3. Trailers in Movie Detail

A button plays the trailer inside Detail, in YouTube's player and in the place of
the header image. It is in the app language when there is one, otherwise in
English. It never plays by itself. Without a trailer there is no button.

Done when: the button plays the right video, the image returns at the end, and
watching it does not count as feedback.

### 4. Availability in other countries

When none of the viewer's services includes a movie in their country, Movie
Detail shows in which other countries it is included, the viewer's services first
("Netflix: Belgium, United States"), then the rest, with a country search. When
they can already watch it here, the row does not help to decide and is omitted.

TMDB already sends every country in the answer that PickOne downloads for Detail,
so it needs no new source. Home keeps recommending only what is included in the
viewer's country.

Done when: the countries match TMDB's answer, the viewer's services come first
under one name even when it changes by country, and the screen credits JustWatch.

Limits: it shows where a movie is listed, not that the viewer can play it from
here. The app and its store page do not mention VPNs, because avoiding a
service's country limits usually breaks its terms.

### 5. iPhone Duo

Every screen was reviewed on the simulator. These needed a change, and have it:

- The rating of eight movies lost the poster on its side, also on other iPhones.
- Home cut off the third movie with the large screen open. It shows three columns.
- The Detail image stopped before the column with the clock.
- The rating panel had an empty gap on one side.

With the iPhone closed, Home keeps three rows and scrolls to the third. Pending:
the App Store screenshots, large text, and a real iPhone Duo.

Done when: the three movies are fully visible with the screen open, every screen
works closed, half open, and open, and the App Store has its screenshots.

To confirm with Apple before planning: the date from which those screenshots are
mandatory. We noted April 2027.

### 6. Small fixes

- `Read more` appears under synopses that are already complete. Done.
- The running time has a different format in Home and in Detail. Done.
- The cast shows `(voice)` in English when the app is in Spanish. Done.
- The `Reset preferences` dialog points at another row. Done.
- The ratings mix present and past (`Love it`, `Didn't like it`). Done: all past.
- The first launch does not say why it asks for eight ratings. Done.
- On an open iPhone Duo with very large text, the Home title and its menu disappear
  while a mood is selected. Done.

## If there is time

- **Share a movie:** send a movie from Detail to another person.
- **App Store rating:** ask for it only after the viewer confirms watching a
  recommended movie and likes it.
- **Open free services directly:** their button opens TMDB today. Each service
  needs a search address that we have tested.

## Later

| Feature | When | Why it waits |
| --- | --- | --- |
| Home Screen widget | 1.2 | Useful once the recommendations are settled |
| Notice when a Watchlist movie reaches your services | 1.2 | Needs notifications and background checks |
| iCloud backup | 1.2 | Changes how the viewer's data is stored |
| Report incorrect availability | After 1.2 | Needs evidence that it happens often |
| Profiles for a couple or household | 2.0 | Changes what the app is for |
| Ask in your own words | No date | Check TMDB's rules on AI use first |
| iPad | No date | Needs its own design |
| Import from Letterboxd or IMDb | No date | Depends on their export files |

Not planned: TV series, accounts, a server of our own, and social features.

## Before publishing 1.1

- Version 1.0.0 is approved and published.
- `MARKETING_VERSION` is `1.1.0`.
- The store texts and screenshots show the new features.
- The privacy policy on the web matches
  [`privacy-policy.md`](../app-store/privacy-policy.md), which now covers YouTube.
- The App Store privacy answers have been reviewed, because trailers load
  YouTube's player.
- The checks in [the release guide](../process/release.md) pass.
