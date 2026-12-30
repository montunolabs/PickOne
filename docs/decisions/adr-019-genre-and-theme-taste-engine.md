# ADR-019 — Decision Engine Based on Genres and Themes

## Status

Accepted on 2026-12-30 by the Product Owner, after comparing it with P1 on
eleven profiles.

It replaces the P1 scoring model, credibility rule, role assignment, anchor
threshold, and normal recall of [ADR-011](adr-011-deterministic-decision-engine-v1.md),
and the page split of [ADR-014](adr-014-bounded-recommendation-suppression-and-recovery.md).
Eligibility, determinism, the full use of every reaction, persistence, recent
suppression, exhaustion, and rollover stay as those ADRs define them.

## Context

P1 knew the genres, release decade, and rating of a movie. On the Product
Owner's iPhone it recommended a horror movie "because you loved" a thriller, and
a music biography "because you liked" a mystery drama. The causes were in the
model:

- one shared genre out of three was enough to name a movie, so "Thriller" linked
  any thriller with any horror movie;
- every genre weighed the same, although a third of all movies are dramas;
- the release decade gave points to unrelated movies;
- one disliked horror movie counted almost as much as one liked horror movie;
- candidates came only from the most popular pages, whatever the viewer liked.

## Decision

The engine compares what movies are about. The model version is `P2`.

**Themes.** `MovieThemeMapper` groups TMDB keywords into 47 themes, such as
supernatural horror or heists. Keywords come from `movie/{id}/keywords`, for
rated movies and for candidates, and stay in memory for seven days. A failed
request leaves the movie without themes; it never removes the movie.

**Weights.** A shared genre or theme counts by its rarity
(`TasteFeatureWeights`). The shares were measured once on 1,376 popular movies
and are part of the model.

**Taste.** `TasteModel` turns reactions into an affinity for each genre and
theme:

- a liked movie always keeps its genre positive;
- a disliked movie counts half when another of the genre was liked, and less
  when most people also rate it badly;
- one disliked movie cannot reject a genre, two or more can;
- horror, animation, family, music, romance, war, western, and documentary
  decide who a movie is for. Without a liked movie of that genre, the engine
  treats it as unproven, not as neutral.

**Score.** `TasteScoring` adds genre and theme affinity, similarity to the three
closest liked movies, the TMDB rating corrected by its number of votes, and the
viewer's favourite genre. Ratings lead while there are few reactions. The release
decade is not used. A saved movie keeps its small advantage and is never rejected
by genre.

**Reason.** Every recommendation needs one of these, in order:

1. a liked movie with the same audience-defining genres, at least one common
   theme, a genre similarity of at least 0.3, and a total similarity of at least
   0.28. When the common theme is specific, the card names it;
2. a specific theme found in two liked movies, or a liked genre among the first
   three of the movie, which are the ones Movie Detail shows;
3. good ratings.

**Roles.** Safe takes the best match in the viewer's favourite genre. Stretch
takes the best match that overlaps little with Safe. Discovery takes a well-rated
movie with fewer than 1,200 votes. Each role relaxes its conditions before it
gives up.

**Recall.** Normal recall requests the first three popularity pages and, at the
same time, up to ten queries from taste: popular and top-rated movies of up to
four favourite genres, and two pages with the themes of liked movies. A failed
taste query is skipped. The expansions cover pages 4–12 and 13–20.

**Stored sets.** `P1` stays readable. The new version changes the cycle
signature, so the first launch replaces a P1 set and keeps its shown history.
Themes are optional fields of the version 3 envelope.

## Evidence

A Python prototype ran both models over the same TMDB data: six profiles used to
adjust the constants, four written afterwards, and the Product Owner's own
reactions. The Swift engine returned the same scores, movies, and anchors as the
prototype for all eleven.

| Measure | P1 | New |
| --- | --- | --- |
| Reasons naming a movie of another audience, of 264 | 13 | 0 |
| Recommended movies with fewer than 100 votes, of 264 | 28 | 17 |
| Hidden favourite in the best 10% of its catalogue, of 67 | 49 | 54 |

The gain on profiles that were not used to adjust the model is small, from 18 to
19 of 26. The clearest improvement is that reasons make sense. Real use should
confirm the rest.

The first version did not require a common theme. On the iPhone it recommended
"The Accountant 2" because of a slow psychological mystery: TMDB gives both the
same three genres. Of 179 reasons that named a movie, 70 had no common theme.
Requiring one removed them and changed neither the recommended movies nor the
hidden-favourite results. Lowering the score of those movies too was rejected: it
did not improve the hidden-favourite results, and a strong penalty worsened them.

Preparing the candidates from the network took a median of 0.8 seconds, against
1.4 before, in seven alternated runs on a simulator. The taste queries run in
parallel; the previous six pages ran one after another.

## Consequences

- Each candidate costs one more request, for its keywords.
- TMDB does not reliably describe pace or plot twists, so the engine cannot learn
  that a viewer likes them.
- Themes depend on TMDB keywords, which volunteers write. Less-known movies have
  few, and some are odd. The engine then relies on genres.
- The theme list and the weights need a new model version to change.
- A viewer with one or two reactions still sees mostly well-rated movies.

## Alternatives considered

- **Raise the anchor threshold only.** It hides the wrong reasons but keeps
  recommending the same movies.
- **Use directors or cast.** Directors changed no measured result, and they need
  another request for every candidate.
- **Use TMDB "similar movies".** The results have no stated reason, so PickOne
  could not explain them.
- **On-device language model or embeddings.** Harder to test, to explain, and to
  keep identical between devices.
