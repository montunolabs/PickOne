# PickOne Product Definition

## Document Status

- Status: `Canonical`
- Last product review: `2026-12-29`
- Product name: **Three for Tonight**, in every language. `PickOne` is the
  internal codename used in this document, the code, and the repository.

This is the single source of truth for what PickOne is, whom it serves, the
problem it solves, and the behavior the product is intended to provide.

If another document conflicts with this one about product intent or user
behavior, this document wins. Milestones define bounded delivery, ADRs define
technical decisions, and the backlog tracks work; none of them independently
redefine the product.

Cross-cutting product terms have one canonical meaning in the
[Product Language Glossary](docs/product/product-language-glossary.md). In
particular, the Viewer Profile is persisted configuration and workflow state;
the Taste Profile is a derived interpretation of current Movie reactions.

## Current Product Development Mode

PickOne is being developed first for the Product Owner's household, with the
Product Owner as the primary viewer and decision-maker represented by the first
local profile. The immediate goal is not broad adoption; it is to make the
decision experience genuinely useful during real movie nights on the Product
Owner's iPhone.

A partner may participate in the decision, but the first version does not model
separate partner preferences or attempt to combine household profiles.
Monetization and external user research remain deferred.

On `2026-11-17` the Product Owner decided to ship: v1.0 targets TestFlight and
then the App Store, with the scope fixed in
[V1 release delivery](docs/process/v1-release-delivery.md). Where an older
section of this document describes iPad support or pilot-only distribution,
that v1.0 scope wins.

The v1.0 main tabs are, in order: `Home`, `Search`, `Discover`, `Watchlist`,
and `Settings`. On `2026-12-26` the Product Owner returned Discover to v1.0 so
people can browse and rate movies, which keeps those movies out of Home.

V1.0 supports iPhone running iOS 26 or later. iPad support is deferred.

## One-Sentence Definition

PickOne is an iOS decision assistant that gives people a few personalized movie
recommendations they can actually watch, so they can stop browsing and start
watching.

## The Problem

People who want to watch a movie often open several streaming applications,
browse large catalogs, compare titles, and still fail to choose anything. The
result is wasted time, decision fatigue, frustration, and sometimes abandoning
the viewing session entirely.

Existing streaming products are designed primarily to expose and retain users
inside catalogs. Search is useful when someone already knows a title. Neither
experience reliably answers:

> What should I watch now, from the services I already pay for?

PickOne exists to answer that question quickly and credibly.

## Mission

Reduce the effort and uncertainty between wanting to watch a movie and starting
one.

## Product Promise

> Open PickOne, receive a few strong movie choices for tonight, understand why they
> fit, and know where each one is included with your subscriptions.

The ideal outcome is not a longer PickOne session. It is a confident viewing
decision followed by leaving PickOne to watch the movie.

## Primary Audience

The initial audience is adults who:

- subscribe to one or more streaming services
- regularly browse without reaching a decision
- are open to recommendations beyond a single catalog
- value a small, useful answer over an exhaustive list
- may choose alone or together with a partner

The first pilot context is the Product Owner's household in Spain, using one
individual profile for the Product Owner. Household movie nights and partner
participation remain useful real-world context, but the first recommendation
model represents only the Product Owner's preferences. This does not limit the
long-term product to one viewer, household, or country.

## Primary Job to Be Done

When I want to watch a movie but do not know which one, help me choose something
that fits my taste and current situation and is included on a service I can use,
so I can start watching without wasting time browsing.

## Product Thesis

PickOne becomes useful by combining three kinds of context:

1. **Stable preference context** — what the viewer tends to enjoy or avoid.
2. **Viewing context** — what feels right tonight, including mood, available
   time, company, and desired intensity.
3. **Availability context** — the viewer's active country and subscribed
   streaming services.

These contexts are combined to reduce decision fatigue, not to maximize
catalogue exploration.

A title is not a valid primary recommendation merely because it matches a
genre. It must be a plausible fit for the viewer and the moment, and it must be
watchable under the active availability constraints.

## Product Principles

### Decisions over discovery

Streaming has an abundance problem. People rarely fail because no movie exists;
they fail because comparing too many plausible options becomes exhausting.
PickOne therefore optimizes for a confident choice, not catalog exploration,
content impressions, or time spent in the app.

PickOne does not exist to make browsing more efficient. It exists to do the
difficult filtering before presenting an answer. A feature that makes browsing
easier while making the final decision harder does not support the core product.

### Few strong, purposeful options

Default to three recommendations. More options should be requested explicitly,
not exposed through an infinite feed. One option provides no meaningful
alternative; larger sets recreate the comparison burden PickOne is intended to
remove.

The three recommendations form a balanced decision set rather than three
interchangeable ranking results:

1. **Safe Choice** — the highest-confidence option and the one most likely to
   minimize regret.
2. **Stretch Choice** — still compatible with the viewer, but meaningfully
   different in mood, style, genre, or another useful dimension.
3. **Discovery Choice** — less obvious than the other two, while retaining a
   credible and explainable connection to the available evidence.

Discovery must feel earned rather than random. When PickOne cannot produce
three eligible choices at the required quality, an honest smaller set is better
than filling a role with a weak recommendation.

### Watchability is eligibility

For the primary experience, a movie unavailable in the active region and
subscriptions is not a useful recommendation. Availability is evaluated before
a movie enters the final decision set; it is not decorative metadata added
after ranking.

### Honesty and explainability over false precision

Every recommendation must state briefly why it fits. Explanations should build
confidence rather than expose technical scoring or generic marketing copy. They
must be supported by evidence PickOne actually possesses and must never imply
knowledge, certainty, personalization, or availability that has not been
established.

When preference evidence or candidate quality is limited, the experience must
represent that uncertainty honestly. A plausible, understandable recommendation
is more trustworthy than unsupported claims of algorithmic intelligence.

### Learn without interrogating

Collect enough information to make a credible first recommendation, then learn
from lightweight real behavior. Do not turn onboarding or normal use into a
questionnaire.

### Context is not permanent taste

“Not tonight” must not be interpreted as “I dislike this.” Product actions must
distinguish temporary intent, stable dislike, prior viewing, and future
interest.

### Preserve user trust

Do not silently replace a useful recommendation set, claim unsupported
personalization, hide availability uncertainty, or imply that rent/buy offers
are included subscriptions.

### Reduce unnecessary decisions

Ask viewers only for choices that are meaningful to them. Persistence,
orchestration, and other implementation details should remain invisible unless
an error requires the viewer to act.

### Decisions over engagement

PickOne optimizes for decision confidence, not clicks, screen views, or session
length. The ideal session is short: the viewer opens PickOne, finds a movie,
starts watching, and leaves the application. Success means helping the viewer
leave with a decision.

### Build confidence before sophistication

The first recommendation experience must demonstrate that PickOne understands
enough about the viewer to be useful without overstating what it knows.
Onboarding, the viewer profile, availability, the Decision Engine, and concise
explanations all exist to establish that confidence.

### AI is optional and the promise is durable

The product is a decision assistant, not a chatbot. The Decision Engine must
produce meaningful recommendation sets from deterministic product rules. AI may
later improve explanations, ranking, personalization, or reasoning, but the
core experience must remain useful when no AI service is available.

Algorithms, scoring models, providers, and implementation technologies may
change. The promise to provide a small, deliberate, watchable, and explainable
decision set should remain stable.

## Target First Product Version

The first product version validates a recommendation-first experience for
individual viewing. It consists of onboarding, a persistent Home selection,
movie detail, availability, explicit feedback, an explicit Pick, later viewing
confirmation, and privacy-safe local pilot measurement. Trailers are a
confidence tool added in version 1.1.
The first complete recommendation experience is the initial confidence test:
technical sophistication has no value unless the resulting choices make sense
to the viewer.

### 1. Onboarding

Onboarding should take approximately two minutes and collect only information
needed to improve the first recommendation set.

#### Region

- propose the country of the viewer's App Store account, where they usually pay
  for their services; without it, the one of the iPhone's region settings, or
  Spain when PickOne does not support it
- show the country above the services and let the user change it, there and
  later in Settings
- support every country for which TMDB lists services
- say so in Settings when the chosen country is not the one of the App Store
  account, and offer to change it; never change it alone, because the viewer may
  have chosen it on purpose
- clear the chosen services when the country changes during onboarding, because
  a service belongs to one country
- when it changes in Settings, keep the chosen services that also exist in the
  new country and require at least one; ratings, Watchlist, and history stay

The country represents where the user intends to watch, not nationality or
language. The app language stays English or Spanish in every country.

#### Streaming subscriptions

- ask which services the user currently has
- load the region's subscription and free services from TMDB, so new services
  appear without an app update
- show the best-known services first and let the user search the full list
- mark free services as `Free`, never among the best-known ones
- leave out stores, separately paid channels, and advertising variants of a
  listed service; a service that is free but also rents counts as a store in the
  countries where it rents
- keep a selected service in the profile and the list even if the source stops
  listing it
- without a connection, use the last downloaded list or the services bundled
  for the region; if there is neither, explain it and offer a retry
- allow multiple selections
- require at least one selected service
- do not preselect a service
- make the list editable after onboarding
- distinguish access included without an additional transaction from rental,
  purchase, and separately paid add-on channels
- do not ask the pilot user to select plan variants; map the Product Owner's
  confirmed entitlements internally

The default first-version promise is content the user can play through the
selected services without an additional payment: included in a plan or free.
Advertising does not make a movie ineligible. Rent, buy, and unselected add-on
channels must not be mixed into that promise. A future plan selector should be
introduced only when a variant materially changes availability and PickOne can
represent that distinction reliably.

#### Taste calibration

Use a versioned catalog of recognizable movie examples with fast responses:

- `Loved it`
- `Liked it`
- `It was okay`
- `Didn't like it`
- `Haven't seen it`
- `Don't know it`

The first time, the screen says why it asks: rating eight movies the viewer has
seen tells PickOne what to recommend. Repeating the calibration does not.

The poster is always visible, because the viewer recognizes the movie by it. On
a screen wider than tall it goes beside the question instead of above it.

The first four responses are informative taste signals and mean the viewer has
seen the movie. `It was okay` is neutral and must not be interpreted as a
positive or negative signal. `Haven't seen it` means the viewer recognizes the
movie but has not watched it. `Don't know it` means the viewer does not identify
the movie. Neither of the latter responses is a positive or negative taste
signal.

The normal flow starts from 12 titles, may use reserve titles up to 15 total
responses, and finishes early after eight informative signals. Reaching eight
signals is a target, not a completion requirement. After 15 responses, a
profile with three to seven signals is accepted with conservative future
personalization. With zero to two signals, the viewer may rate an additional
optional block or continue with broad, availability-filtered future
recommendations without a strong-personalization claim.

Onboarding completion is automatic. PickOne already knows when calibration has
finished because eight informative signals have been reached, the normal flow
has ended with three to seven signals, the viewer has explicitly chosen
`Continue` from the low-signal decision, or the optional extension has reached
eight signals or exhausted its six titles. These conditions trigger completed-
profile persistence immediately; they do not lead to a separate confirmation
screen or require a `Save preferences` action.

The only explicit completion-related choice is the meaningful low-signal
decision between `Rate more movies` and `Continue`. After the last valid action,
successful persistence enters the application automatically. A detectable
persistence failure keeps the completed draft and current onboarding state,
shows retry UI, and never enters the application.

Concrete title reactions are more informative than genre selection alone. The
catalog should be optimized for recognition while remaining deliberately diverse
in genre, tone, pace, era, popularity, and language without claiming scientific
precision.

PickOne builds the catalog from TMDB for the viewer's region. Each of its 21
positions asks for one kind of movie and picks at random among the six best known
that fit:

- five positions ask for movies from the last two years;
- a movie or franchise appears once, and at most one position accepts
  superheroes;
- the first eight positions include one movie in the country's main language and
  one in a language other than it and English;
- where TMDB knows too few releases for a position, it is completed with movies
  released elsewhere;
- movies the viewer has already rated are not asked again while a position has
  other options.

The Product Owner approves these rules, not each title. PickOne prepares the
catalog before calibration, waits visibly for no more than two seconds, and then
uses the new catalog, the last one it built, or the bundled one, in that order. A
fallback catalog can repeat rated movies. Once a flow starts, its exact catalog
snapshot is frozen through completion and relaunch; a late or newer catalog can
affect only a later onboarding or recalibration flow.

Calibration cards use the title in the app language as the primary title and an
original or English title with the release year as secondary recognition
context. The bundled catalog preserves both title forms and year as fallback
metadata when localized TMDB hydration is unavailable.

When both title forms are equivalent after ignoring case and trivial whitespace
differences, the card shows the title only once with the year. Distinct title
forms remain on two lines. This comparison does not perform linguistic,
punctuation, or diacritic normalization.

Milestone 5 initially preserved calibration reactions separately from
Watchlist watched state. Milestone 7 supersedes that temporary boundary with a
single Viewer Movie State: informative calibration responses become current
Movie reactions and watched facts, while Watchlist remains future intent for
an unwatched movie.

Progress visualization, animations, transitions, and completion feedback are
deferred to a dedicated onboarding UX-polish milestone. This completion-flow
decision does not introduce a progress indicator.

#### Deferred preference controls

Names, avatars, manual genre choices, language preferences, family or maturity
constraints, accounts, and household profiles are outside Onboarding v1. They
may be introduced later only when observed product needs justify the added
questions.

### 2. Home — “Three for Tonight”

Home is the primary product surface. It opens with three recommendations, not a
generic catalog and not an empty text composer. It should feel as if PickOne has
already done the difficult filtering rather than asking the viewer to search a
database.

The Product-approved Milestone 9 Home visual direction and Design evidence are
tracked in [issue #57](https://github.com/montunolabs/PickOne/issues/57). Its
[scoped implementation specification](docs/milestones/milestone-9-home-implementation.md)
defines the technical handoff for Home; it does not declare the whole milestone
accepted or replace the behavior in this document.

The set should contain:

1. **Safe Choice** — the best match in the genre the viewer prefers
2. **Stretch Choice** — a good match that is clearly different from the first
3. **Discovery Choice** — a well-rated movie that few people know, connected to
   the viewer's preferences

Home is titled `Tonight` / `Esta noche`. The three recommendations are equal
rows, poster on the left and decision facts on the right, that fit together on
an iPhone screen at standard text sizes. A smaller screen or larger text grows
the rows and scrolls instead of hiding content. A screen too low for three rows
but wide enough, such as an open iPhone Duo, shows three columns with the poster
on top, so the three movies are still seen at once. Home always follows the finger
when dragged, even when everything fits. A row keeps its size while its
artwork loads, while it is chosen, and while its movie is replaced, so no action
moves the other two. Each row shows one genre and the logos of the services that
include the movie; a long title takes a smaller size before any text is cut. The
remaining movies keep their place even when the engine gives them a different
role, and the replacement takes the vacated one.

The labels presented to users may evolve, but the set should feel deliberate
rather than like three interchangeable results.

Each recommendation communicates at a glance:

- title and artwork
- a short reason it fits
- streaming service where it is included
- runtime
- release year and useful genre or tone context
- whether it has already been saved or watched

The short reason uses the strongest supported semantic evidence in this order:

1. saved Watchlist intent combined with a real taste match;
2. a positive `Loved it` or `Liked it` movie anchor;
3. a theme found in several liked movies, or a genre the viewer likes;
4. good ratings.

The Safe, Stretch, or Discovery role communicates how the set was composed.
Diversity alone never replaces the reason that the movie fits.

A card may name a movie only when the viewer currently rates it `Loved it` or
`Liked it`, both movies suit the same audience, and they share a theme. Horror,
animation, family, music, romance, war, western, and documentary define an
audience: a thriller is not a reason to recommend a horror movie, even if both
are thrillers. Two movies with the same genres and no common theme can still be
very different, so the card then names the genre the viewer likes.

When the shared theme is specific, the card names it, as in `Supernatural
horror, like Hereditary`. When it is broad, such as grief or family, the card
names the movie and the reaction, as in `Because you loved Arrival`. The copy
stays short enough to be read in full. A stored reason must still match the
current reaction when the set is restored or published.

The viewer's taste follows these rules:

- liking one movie of a genre keeps that genre welcome, even if others of the
  genre were disliked;
- disliking one movie never rejects its genre, and disliking a movie that most
  people rate badly counts even less;
- disliking two or more well-rated movies of an audience-defining genre, without
  liking any, stops recommending it. A saved movie is exempt;
- an audience-defining genre without any reaction is unknown, so it cannot be
  the Safe Choice.

A card only names genres that Movie Detail also shows for that movie.

Every genre named to the Viewer must use a human-readable label. TMDB genre IDs
may support internal identity, comparison, and scoring, but they must never
appear in recommendation copy. If a supported genre signal has no readable
label, PickOne must resolve it from trusted hydrated metadata or treat that
signal as unrenderable; it must not fall back to copy such as `genre 28`.

#### Pick and decision sessions

Every recommendation exposes a compact, visually quiet pill with visible
`Pick` / `Elegir` text and no icon in its normal state, a movie-specific
accessibility label, and a hint explaining that choosing does not mark the
movie watched. While saving, it shows progress and cannot be activated again;
only after durable success does the active card show a checkmark with `Picked` /
`Elegida` and an outline. The chosen card then replaces its Pick and feedback
actions, in the same space, with a cancel button and the prominent action that
opens a service that includes the movie. There is no separate visual notice; the
result is announced to VoiceOver. System accessibility adaptations, including Reduce Transparency,
take precedence over decorative transparency and preserve legibility. The
earlier icon-only Pick proposal and its first-use coach-mark
requirement are superseded. Pick is a session decision, not watched state,
Taste evidence, Watchlist intent, or a request to regenerate Home.

One Pick is active at a time. It may be replaced or cancelled while preserving
the earlier action as `superseded` or `cancelled` history without inferring
watched state or dissatisfaction.

A recommendation session starts when an active Home displays at least one
usable recommendation. Related Detail navigation remains in that session, and
`Give me three more` adds an observed set without restarting it. Only foreground
time counts. Background pauses timing; 30 minutes of wall-clock inactivity
closes an undecided session as abandoned without deleting it. A later valid
surface begins a new session even if it displays an older Decision Set.

PickOne measures foreground time to the first and final Pick. A Pick recovered
without trustworthy session timing remains a valid choice with unavailable
timing and is excluded from time-to-decision; it is never reported as zero.

### 3. Recommendation-set persistence and refresh

The current set persists when the app is closed and reopened. A user must not
lose an interesting suggestion merely because they switched apps or wanted to
discuss it with a partner.

The set changes when:

- the user explicitly requests another three
- feedback makes a replacement appropriate
- the active profile, region, services, or viewing context changes
- an accepted freshness policy expires the set

While Home replaces the whole set, each card says that it is finding more, so
movies chosen for the previous country or services never look current.

Provide a visible action such as `Give me three more`. It stays in the Home
header as `Three more` / `Otras tres`, reachable without scrolling. Pull to refresh may exist
as a secondary shortcut, but it must not be the only way to request a new set.

The active set cannot repeat as the result of a replacement request. Watched,
Movie reactions, and `Not interested` are permanent title exclusions unless the
Viewer explicitly edits that state. Exact availability and credibility remain
non-negotiable.

The recommendation cycle is identified by the engine version, current Movie
reactions, region, selected services, and explicit viewing context. A Movie-
reaction change creates a new cycle identity because it changes the derived
Taste Profile. Complete shown history is retained for diagnosis, but previously
shown without feedback is not a permanent exclusion. Only a bounded recent
window suppresses otherwise valid titles; older titles outside that window may
return after never-shown candidates and progressive recall are exhausted.

Watchlist, watched, and `Not interested` changes update mutable eligibility and
repair the set without deleting complete history. Watched, reactions, and `Not
interested` never become rollover candidates. `Give me three more` must execute
one real progressive recovery strategy rather than repeat an unchanged
deterministic empty operation.

A reaction recalculates Taste Profile and rebuilds evidence, but it should
retain other visible titles that remain eligible, credible, and explainable.
Watched and `Not interested` normally replace only the affected title. A
smaller or zero set is honest only after the complete accepted strategy; an
exhausted state is explained and offers actions that can change the underlying
inputs instead of another known no-op refresh. Exhaustion suppresses that same
deterministic operation for 24 hours, then restores `Give me three more` so a
later TMDB catalog or availability change can be discovered. It never becomes
a permanent lock.

If the stored recommendation envelope is corrupt or incompatible, PickOne
preserves the unread bytes for diagnosis and attempts to generate and persist a
replacement set from current trusted inputs. If recovery cannot complete, Home
shows a retryable failure. Recommendation recovery never resets or modifies the
Viewer Profile, Watchlist, or Search History.

PickOne derives one complete Taste Profile from every current Movie reaction.
It does not silently omit reactions whose movie metadata cannot be hydrated and
does not describe such a partial interpretation as personalized. When complete
Taste Profile hydration fails, Home retains only a previously persisted set
that remains provably safe under the current state; otherwise it shows Retry.
Candidate-specific enrichment failure remains separate and may exclude only
the affected candidate when the remaining complete input is sufficient.

### 4. Lightweight viewing context

The default home experience works without another form. When it does not fit the
moment, Home's title opens a menu with seven choices:

| Choice | Movies |
| --- | --- |
| Funny | Comedies, without horror |
| Scary | Horror, without animation or family movies |
| Suspense | Thriller, crime, or mystery, without horror or comedy |
| Action-packed | Action or adventure |
| Romantic | Romance |
| New releases | Released in the last 6 months |
| Short | Less than 100 minutes, checked in each movie's own data |

No choice recommends short films. The choice replaces the title, and one tap removes it. It applies to the three
movies, to "Three more", to replacements, and to saved movies. It ends at 5 in
the morning and never changes the viewer's taste. It also wins over that taste
for the night: "Scary" recommends horror to a viewer who usually rejects it.

When fewer than three movies within the release window fit, Home also looks at
earlier years and says so in one line. "New releases" looks back a full year
instead, never further, and may find nothing. Home never says that a movie is new
on a service: the source has release dates, not the date a movie reached a
service.

### 5. Movie state and feedback

Watch state, Watchlist intent, and preference are distinct meanings:

- Watchlist means an unwatched movie saved for the future;
- watched is an independent fact that may be assigned from any Movie Detail;
- a Movie reaction implies watched and replaces any earlier reaction;
- removing a reaction preserves watched;
- `Not interested` means an unwatched title is excluded stably, but it is not a
  dislike of its genre or themes;
- explicit rewatch intent is not supported in this version.

Rating, watched, `Not interested`, and Watchlist actions apply the transition
rules accepted in Milestone 7. Conflicting prior intent is removed rather than
silently restored later. PickOne must not interpret a detail open, trailer
play, or passive impression as watched or as feedback.

Changing a Movie reaction recalculates the Taste Profile and regenerates Home
from the latest state snapshot identity while preserving complete diagnostic
history. Other visible recommendations remain when their evidence can be
rebuilt as eligible, credible, and explainable under the new snapshot. Home
communicates a successful update discreetly: the affected row says that it is
finding another movie, and the replacement appears in the same place marked as
`New` / `Nueva`, without a notice that covers or moves the cards. A stale generation can never
replace a result built from newer Viewer Movie State.

Every Home recommendation keeps the existing native per-card feedback menu,
without requiring navigation to Movie Detail. It separates four ratings
(`Loved it`, `Liked it`, `It was okay`, `Didn't like it`) from two different
actions: `Already watched` and `Not interested`. These are four ratings, not
six. Rating establishes watched; `Already watched` records viewing without
inventing a rating and ends without a follow-up rating prompt. `Not interested`
is available only for unwatched titles and excludes only that title; it is not
negative Taste evidence. Discover offers the same ratings,
`Add to Watchlist`, and `Not interested` from a button on each poster, so
rating several known movies does not require opening each one. Movie Detail
remains the full editing surface, with `My movies` routing to it. Passive card impressions and navigation never
become feedback.

Twelve hours after an active Pick, returning to Home may show a
viewing confirmation in a dismissible bottom sheet that never moves the cards: `Yes, I watched it` / `Sí, la vi`, `Not yet` / `Todavía
no`, or `I didn't watch it after all` / `Al final no la vi`. `Not yet`
postpones the prompt for 24 hours. Closing the sheet answers nothing: Home does
not ask again until the app is next started. After three postponements the prompt stops
appearing automatically and remains accessible in `My movies`.

Confirmed viewing establishes watched state and durable PickOne provenance,
then offers an optional reaction step. Provenance does not depend on providing
a reaction. A reaction captured there updates current Taste evidence and also
becomes an immutable satisfaction snapshot for that decision; later edits do
not rewrite the historic outcome. A direct rating or `Already watched` action
without a prior Pick creates no PickOne provenance. The direct `Already watched`
action does not launch the separate post-Pick viewing-confirmation or optional
satisfaction flow; that Milestone 8 flow and its measurement remain unchanged.

`My movies` shows confirmed provenance as a compact line, `Chosen with Three
for Tonight` / `Elegida con Three for Tonight`, separate from the current
reaction. Marking the movie unwatched hides the badge. Metric
retention, metric deletion, and Reset preferences never remove provenance while
the watched fact remains current.

### 6. Movie detail

Detail exists to build enough confidence to make the decision. It should
prioritize:

- synopsis
- the PickOne recommendation reason
- runtime, year, genres, and key credits
- where it is included in the active region
- trailer when an appropriate official video is available
- Watchlist and watched state
- rating and `Not interested` feedback
- the optional provider handoff action

Under the main button, Detail offers two actions: `Watchlist`, and `Have you seen
it?`, which opens a panel with the four reactions, `Watched`, and `Not
interested`. The panel closes once the answer is saved, and the button then shows
that answer. This keeps the synopsis on the first screen.

For Milestone 9's future presentation, Detail must show the known movie state
instead of repeatedly asking for feedback:

- An existing reaction is shown in words, with `Change rating` and the
  existing editing and removal actions.
- Watched without a reaction is shown as watched, with optional `Rate`; no
  rating is requested automatically.
- `Not interested` is shown with an undo action.
- With no feedback, a `Rate` entry near the title opens the same native menu
  pattern as Home, offering only actions valid for the current state.

The previously explored permanent strip of four reaction icons in Detail is
not the accepted direction. These are accepted behavior and interaction
boundaries, not approval of Detail's final layout or authorization to implement
Milestone 9. Existing transitions, including removal of a reaction while
remaining watched and undoing `Not interested`, remain governed by ADR-012.

A trailer is supporting evidence, not an autoplay surface. If no suitable
trailer exists, omit the section gracefully:

- A `Watch trailer` button sits over the header image. Nothing plays, and nothing
  reaches YouTube, until the viewer taps it.
- The trailer then plays in YouTube's player, in the place of the image, and stays
  still while the page scrolls. The image returns when the trailer ends or is
  closed.
- It is in the app's language. Otherwise it is in English, and the button says so.
- If it cannot play, Detail says so and offers to open it in YouTube.
- Watching a trailer never counts as feedback or as a Pick.

Availability is presented directly in Detail rather than hidden behind a
handoff action. Detail content and availability may load in parallel;
availability has its own loading and failure state and must not block otherwise
usable movie information.

When none of the viewer's services includes the movie in their country, Detail
says in which other countries it is included:

- A row names the viewer's services first (`Netflix: Belgium and United States`),
  or counts the countries when there are more than two. The row is omitted when a
  selected service already includes the movie here, or no other country does.
- It opens a list of countries, filtered by one of the viewer's services or showing
  all of them, with a country search.
- Rent, buy, and separately paid channels do not count. A service keeps one name in
  every country and plan.
- It reports where a movie is listed, not that the viewer can play it from here. It
  never changes what Home recommends.

### 7. Availability

Availability is a recommendation eligibility rule for the first product
version, not decorative metadata added after ranking.

The product must evaluate:

- active viewing country
- selected providers
- selected plan or entitlement where the source distinguishes it
- monetization type
- known freshness and coverage limitations

Primary recommendations should be included with at least one selected
plan in the active region without additional transactional payment. Rent, buy,
and separately paid add-on channels are ineligible unless a future product
decision explicitly enables them. Free and ad-supported access is eligible when
the viewer selected that service.

Recommendation candidates come from TMDB Discover and from every saved,
unwatched Watchlist movie, whatever its popularity. Discover provides the most
popular movies and also movies of the genres and themes the viewer likes. A saved movie competes under
the same eligibility, credibility, and recent-suppression rules as any other;
saving it does not guarantee a place in the set.

Home recommends only movies released within the viewer's release window. Settings
offers the last 2, 5, or 10 years, or any date; the default is the last 2 years.
A saved, unwatched Watchlist movie competes whatever its release date, because
saving it is an explicit choice. A movie without a known release year is not
recommended while a window applies. Changing the window regenerates Home and
keeps its history; it does not affect Search, Discover, or the Watchlist.

TMDB Discover may generate candidates, but it is not final availability proof.
Before a movie becomes eligible, its movie-level provider response must contain
a selected provider under the active region's `flatrate`, `free`, or `ads`
entries.

Availability data must carry required TMDB and JustWatch attribution. When a
direct provider deep link is unavailable, the product must not manufacture or
imply one.

Availability checks distinguish three outcomes:

- `eligible` — valid current evidence contains at least one selected
  provider under the active region's `flatrate`, `free`, or `ads` entries
- `ineligible` — valid regional evidence exists, but it does not satisfy the
  selected-provider eligibility rule
- `unknown` — regional evidence could not be obtained or verified

Missing evidence, an absent active-region entry, source failure, and invalid
data are `unknown`, not proof that a movie is unavailable. Unknown titles fail
closed for primary recommendation eligibility while remaining distinct from
ineligible titles.

Detail names every selected provider for which eligibility is verified. Its main
button opens the service with a search for the title (`Watch on Netflix` /
`Ver en Netflix`). HBO Max and Disney+ only search inside their app: without it,
the button opens the home page of the service. With several services it shows their logos and offers a
choice. A separate line names the services only when the button cannot open all
of them. When PickOne has no link for any of them, the button opens the
country-specific watch URL returned by TMDB and says so. Detail has no other link
to TMDB.

When no selected service includes the movie but another one shows it for free,
Detail says where (`Free on rtve` / `Gratis en rtve`), names three services at
most, and opens it like any other. Such a movie stays ineligible for Home.

PickOne does not open the movie's own page in a service. TMDB returns no such
link and it cannot be derived from a movie ID.

### 8. Supporting surfaces

The first-version main tabs are, in order: `Home`, `Search`, `Discover`,
`Watchlist`, and `Settings`. Home replaces the current first Discovery surface,
and Discovery takes the tab position currently occupied by Ask. The existing
Ask code is retained as a later-milestone asset but is not exposed as a main
tab in Milestone 6.

Search, discovery, watchlist, and movie detail remain useful, but support the
decision product:

- **Search** helps when the user already knows a title.
- **Discovery** allows deliberate catalog exploration without becoming Home.
- **Watchlist** preserves future intent and informs recommendations.
- **My movies** is the accepted Settings history for ratings, watched movies
  without a rating, and `Not interested`, with filters for each group; it
  excludes Watchlist-only titles.
- **Detail** supplies evidence for a decision.
- **Ask** later supports precise requests that quick context cannot express.

## Ask and Natural Language

Free-text `Ask` remains part of the product vision but is not the primary
first-version entry experience.

It is a later enhancement for specific intent such as:

- “A romantic movie with emotional weight, but not too sad.”
- “Something about samurai released in the last five years.”
- “A smart science-fiction movie like Arrival, under two hours.”

Ask should use the same profile, region, subscription, watch-history, and
availability rules as Home. It must not become a separate recommendation system
or a general-purpose chat experience.

The existing stubbed Ask flow is a technical and UX learning asset, not the
current definition of the product.

## Shared Viewing and Household Direction

Choosing with a partner is a core long-term use case. The intended product
direction includes:

- distinct taste profiles
- shared household subscriptions
- selection of who is watching
- recommendations that seek a credible intersection of preferences

Full household and account infrastructure is not required for the first
individual recommendation version. The pilot persists one local profile for the
Product Owner. Joint movie nights may inform qualitative feedback, but partner
preferences are not a recommendation input in this version.

Future household work should be justified by observed decision problems rather
than added only to preserve hypothetical flexibility.

## Success Definition

The primary outcome is a viewing decision, not engagement with PickOne.

### North-star candidate

Percentage of recommendation sessions that reach an explicit Pick within five
minutes of foreground decision time.

### Supporting signals

- foreground time to first and final Pick
- percentage of sessions reaching Pick and later confirmed watched
- `Loved it`/`Liked it`, `It was okay`, and `Didn't like it` outcomes after a
  confirmed PickOne-assisted viewing
- observed Decision Sets and `Give me three more` actions per session
- successful `Already watched` actions originating from Home
- technical recommendation-search duration, expansion, and outcome
- qualitative confidence and frustration reported in the pilot

The funnel is staged: Pick indicates decision utility, confirmed watched adds
PickOne-assisted viewing, and an optional reaction adds satisfaction evidence.
Missing satisfaction is unknown. Time spent, screens viewed, passive Detail
opens, and catalog impressions are not success metrics by themselves.

### Initial product hypothesis

For viewers who currently browse multiple streaming catalogs without deciding,
three personalized and watchable recommendations will reduce time-to-decision
and increase the probability of starting a movie.

The hypothesis is not validated merely because the app builds, produces
recommendations, or passes a device smoke test.

## Privacy and Trust Boundaries

- collect only preference and product-behavior data needed for accepted
  recommendation and measurement purposes
- keep Milestone 8 pilot measurement on-device, with no backend, analytics SDK,
  account, sync, or remote transmission
- retain completed measurement sessions for 180 days and provide local
  `Pilot insights`, export, and measurement-only deletion in Settings; both the
  recording and its screen exist only in Debug builds, so the published app
  stores no sessions, timings, or searches, while Picks and their confirmations
  keep working
- preserve durable PickOne viewing provenance independently from measurement
  retention or deletion
- store semantic identifiers, explicit actions, required timing, and bounded
  search evidence rather than exhaustive navigation or duplicated movie data
- do not collect raw natural-language requests by default for analytics
- require a separate privacy decision before any future remote measurement;
  vendor SDKs and generic property dictionaries do not belong in Domain
- explain any future account, sync, or remote-profile behavior before enabling
  it
- allow users to edit subscriptions, region, preferences, watched state, and
  feedback
- do not claim that a recommendation is personalized until meaningful signals
  are actually used
- communicate availability as current best-known information, not a guarantee

## Current Baseline vs Target

The current application already provides:

- discovery
- search and search history
- movie detail with cast photos and similar movies, taken from TMDB's
  recommendations because its "similar" list is mostly unrelated titles
- one recoverable Unified Viewer Movie State for current reactions, watched
  facts, `Not interested`, and future Watchlist intent
- a stubbed free-text Ask experience
- regional subscription-availability evidence in Movie Detail
- resumable onboarding and recalibration with streaming-service selection and
  an exact frozen catalog snapshot resolved from validated remote, last-valid
  cached, or bundled content
- a persistent editable local viewer profile and Settings surface
- continuous reaction editing from Movie Detail, complete Taste Profile
  recalculation, and Home reconciliation that preserves shown history while
  rejecting obsolete work
- the `My movies` Settings history for ratings, watched-only movies, and `Not
  interested`, separate from future Watchlist intent
- the deterministic Decision Engine and persistent “Three for Tonight” Home
  implementation from PR #31, including structured explanations, refresh,
  repair, Movie Detail routing, and the accepted positive-anchor boundary,
  extended in Milestone 7 to regenerate or repair from the latest Viewer Movie
  State

Milestones 6 and 7 are complete. Milestone 7 includes Unified Viewer Movie
State, continuous reactions and Taste Profile updates, stable Home
reconciliation, direct feedback, `My movies`, bounded exhaustion recovery, and
remote/cached/bundled frozen calibration catalog resolution. The corrective
P0 validation on the retained iPhone passed on `2026-09-07`: Home recovered,
feedback replaced only the affected card, the surrounding movie surfaces
remained coherent, the extreme `5.683 s` recovery wait was accepted, and the
household utility checkpoint passed. The exact recovery policy is defined in
[Milestone 7 P0 — Home Exhaustion Recovery](docs/milestones/milestone-7-p0-home-exhaustion-recovery.md).

Milestone 8 functionality was implemented through PRs #51–#53: explicit Pick,
bounded recommendation sessions, later non-blocking viewing confirmation,
durable PickOne provenance, English/Spanish localization for affected surfaces,
and local `Pilot insights`. PR #54 supplied integration evidence and documentary
closure without changing production behavior. The
Product Owner reports functional success on a clean iPhone 18 Pro installation,
including export, languages/accessibility, confirmation and deletion;
`Already watched` retains the other two movies. The prior installation is no
longer accessible following a device change, so no physical M7 upgrade is claimed.
Controlled upgrade evidence, remaining human checks and acceptance gates are
recorded in [M8 integration](docs/engineering/validation/pilot-integration.md).
The pending physical checks were subsequently reported successful in aggregate
on `2026-10-03`, without additional execution metadata or individual results.
The Product Owner explicitly accepted M8 closure on `2026-10-03`, with the
controlled-upgrade evidence and inaccessible-installation limitation documented.
M8 is complete; PR #54 merged after final-SHA review and green CI. The accepted
[specification](docs/milestones/milestone-8-pilot-measurement.md) and ADR-015
continue to bound behavior.

Visual long-search feedback and explicit incorrect-availability feedback
remain future work. A Pick coach mark is not required by the accepted
compact-pill direction. Whole-app localization is planned
for Milestone 9; Milestone 8 localizes only its new and modified surfaces.
Reported selection-notice layout shifts and abrupt transitions also belong to
the visual milestone, with no visual adjustments in PR4.

## Explicit Non-Goals for the First Product Version

- infinite personalized feed
- maximizing session duration
- general-purpose AI conversation
- social feed, public profiles, user reviews, or follower relationships
- collaborative filtering at scale
- cross-device accounts and sync
- push notifications
- support for TV series
- direct playback hosting
- a guarantee that third-party availability data is always complete
- replacing streaming-service applications after the user decides

## Accepted Product Decisions

As of the last review:

- PickOne is developed first for the Product Owner's household and must prove
  useful there before external validation, monetization, or public distribution.
- The pilot uses one editable local profile representing the Product Owner.
- Home, not Ask or generic discovery, is the primary product surface.
- The default recommendation set contains three movies.
- The default set is deliberately composed as Safe Choice, Stretch Choice, and
  Discovery Choice; these are product roles rather than three interchangeable
  ranking positions.
- Onboarding captures region, subscriptions, and title-based taste signals.
- Subscription and regional availability are primary eligibility constraints.
- Included subscription access is distinct from rent or buy availability.
- A cold start opens on three unlit doors. The third lights up, its light falls
  towards the viewer, and the name appears. The scene lasts about a second, never
  delays loading, ends on a tap, and does not repeat when returning to the app.
  Reduce Motion shows only the final image; VoiceOver skips the scene.
- Recommendation sets persist across app launches until deliberately refreshed
  or invalidated.
- A visible new-set action is required; pull to refresh is optional support.
- Every recommendation explains why it fits and where it is included.
- Feedback distinguishes stable preference from temporary mood.
- Trailers belong in Detail when suitable video metadata exists.
- Natural-language Ask is a later enhancement using the same decision rules.
- Shared viewing is an important future direction, but separate or combined
  household profiles are outside the first individual version.
- The first pilot market is Spain (`ES`). v1.0 opens every country for which
  TMDB lists services; the viewer can change the proposed country.
- Selectable services are the subscription services TMDB lists for the
  viewer's region, filtered by PickOne (ADR-017). Netflix `8`, Amazon Prime
  Video `119`, Disney Plus `337`, and HBO Max `1899` remain bundled for Spain.
- The pilot entitlement maps Netflix's highest plan to provider `8` and
  ad-free Prime Video to provider `119`.
- Onboarding asks for services, not plan variants. The known pilot
  entitlements are mapped internally; plan selection remains deferred until it
  materially and reliably changes availability.
- Onboarding shows the country inside service selection rather than as a
  separate screen, requires at least one service, and preselects none.
- Onboarding progress is resumable. Successful completion atomically commits
  profile lifecycle and informative Movie reactions while preserving Search
  History and every unrelated Watchlist intent. When completion upserts a
  reaction for a movie currently saved, that same atomic transition removes
  only that movie's conflicting Watchlist intent as required by ADR-012.
- Onboarding completes automatically after the last valid action. There is no
  intermediate `Ready to save your preferences?` state, completion confirmation
  screen, or `Save preferences` button.
- The viewer's only explicit completion-related choice is `Rate more movies`
  or `Continue` when normal calibration ends with zero to two informative
  signals.
- A detectable final-persistence failure retains the completed draft and
  current onboarding state, exposes retry, and never routes into the
  application.
- Informative-signal count is calculated in Domain from the four informative
  reactions and is not persisted independently.
- Calibration uses titles in the app language with bundled localized, original or
  English, and year fallbacks to reduce false `Don't know it` responses.
- A movie with no title in the app language keeps its original one when it uses
  the Latin alphabet; otherwise PickOne shows the English title.
- Equivalent localized and original or English titles are shown once with the
  year; distinct title forms remain visible together.
- The Milestone 5 calibration catalog is the bundled fallback.
- Preferences can edit services, restart full calibration, or reset the profile
  with confirmation. Milestone 7 adds individual reaction editing through Movie
  Detail while `My movies` remains a read projection that routes there.
- Preferences and About use `Settings` as the accepted fifth main tab.
- Recalibration owns only calibration progress. Completing it preserves the
  region and current service selection from the active profile, including
  service edits made while recalibration is in progress.
- Eligibility means included in a selected service, by plan or for free, without
  an additional transaction. Advertising alone is not a universal exclusion.
- Amazon Video stores, rent, buy, unselected Amazon Channels, and other
  separately paid add-ons are excluded.
- TMDB Discover is candidate generation only. Final eligibility requires the
  exact selected provider in the movie-level `flatrate`, `free`, or `ads`
  response of the viewer's region.
- Availability is verified when a recommendation set is generated and
  revalidated before handoff when the previous verification is more than
  24 hours old.
- “Three for Tonight” does not expire automatically during the pilot. If
  revalidation invalidates one title, replace that title rather than discarding
  the complete set.
- If fewer than three eligible high-confidence movies exist, show the smaller
  honest set instead of violating availability or quality constraints.
- The pilot may use TMDB's country-specific watch page as an honest fallback
  handoff. It must not be presented as a direct provider link.
- Availability copy must identify JustWatch as the source, state that
  availability may change, and preserve required TMDB attribution.
- Movie Detail presents availability immediately under the title rather than
  requiring a handoff action to discover it.
- Detail names all selected providers verified as subscription services in the
  active country and offers to open the title's search in them.
- Availability loading and failure never block otherwise usable Detail content.
- Valid regional evidence produces either `eligible` or `ineligible`; missing,
  invalid, or unobtainable regional evidence produces `unknown`.
- The pilot uses the exact English copy and behavior bounded by Milestone 4,
  including brief JustWatch attribution beside availability and full TMDB and
  JustWatch attribution in About.
- The TMDB regional watch page is opened only when PickOne has no link for the
  movie's services, never as a provider deep link.
- When PickOne has no link for a movie's service, the Home watch button opens
  that TMDB page and names TMDB as its destination.
- The Decision Engine compares genres and themes with the deterministic rules in
  ADR-019. ADR-011 keeps the eligibility and persistence rules.
- Main navigation for Milestone 6 is `Home`, `Search`, `Discover`, `Watchlist`,
  and `Settings`; Ask remains implemented but hidden until its later milestone.
- Recommendation-cycle identity includes engine version, current Movie
  reactions, region, selected services, and viewing context. Watchlist changes
  repair or invalidate current eligibility without clearing already-shown
  cycle history.
- Recommendation-envelope corruption or incompatibility preserves the unread
  bytes, attempts regeneration, and exposes Retry if recovery fails without
  modifying profile, Watchlist, or Search History.
- Recommendation explanations prefer Watchlist intent plus a real taste match,
  then a positive movie anchor, then a liked theme or genre, then good ratings. Product roles communicate composition; diversity is not a
  substitute for fit evidence.
- Recommendation copy never exposes numeric genre IDs. A genre may be named
  only from trusted human-readable metadata; unlabelled genre evidence must be
  resolved, omitted, or cause explanation repair rather than produce an
  internal fallback such as `genre 28`.
- A card names a liked movie only when both have the same audience-defining
  genres and a common theme, and names that theme when it is specific.
- Viewer Profile is persisted viewing configuration and calibration lifecycle;
  Taste Profile is derived from current Movie reactions and the Decision Engine
  version rather than persisted as another source of truth.
- Taste Profile generation is all-or-nothing across current Movie reactions.
  PickOne never generates or publishes a recommendation set from a silently
  incomplete Taste Profile; failure retains only independently proven-safe
  content and otherwise exposes Retry.
- After Milestone 7 migration, Viewer Profile no longer persists a reaction
  map; Viewer Movie State is the single persisted owner of current reactions.
- Watchlist means future intent for an unwatched movie. Watched is an
  independent fact available from any Movie Detail; a reaction implies watched,
  and explicit rewatch intent remains unsupported.
- Watchlist's final Milestone 7 surface contains future intent only; its former
  watched section moves to the accepted `My movies` history.
- `My movies` is the final Settings label for current ratings, watched-only
  movies, and `Not interested`; Watchlist-only titles do not appear there.
- `Not interested` is a stable unwatched title exclusion. It does not become a
  negative genre or theme affinity and is not available for a watched movie.
- Viewer Movie State transitions clear conflicting intent according to
  Milestone 7 without restoring it later: rating or watched removes Watchlist,
  unwatching removes a rating, and saving to Watchlist clears `Not interested`.
- A reaction change recalculates Taste Profile under a new non-reusable state-
  snapshot identity, preserves complete diagnostic history and bounded recent
  suppression, and keeps other visible titles only when their rebuilt evidence
  remains eligible, credible, and explainable.
  Watchlist, watched, and `Not interested` changes normally repair only the
  affected title without clearing complete or recent history; obsolete work
  cannot publish.
- Normal preference reset removes reactions and `Not interested` while
  preserving watched, Watchlist, Search History, and complete shown history. It
  starts a fresh recent-suppression epoch so Home can generate again.
  Recalibration upserts only informative reactions; `Haven't seen it`, `Don't
  know it`, and omitted movies never erase existing movie feedback.
- Calibration catalog resolution prefers a catalog built from TMDB, then the
  last one built, then bundled content after at most two visible seconds. A flow
  freezes its exact snapshot through completion and relaunch.
- The selection rules require Product Owner approval; the resulting titles do
  not.
- Local viewer-state recovery tries the active envelope, a previous valid copy,
  and legacy migration while preserving unread bytes. Only total recovery
  failure may offer an explicit destructive reset; no failure fabricates empty
  viewer state.
- Recovery that must roll back to an earlier saved snapshot says so and asks the
  Viewer to review Settings; a normal first migration does not show a false
  warning.
- Milestone 8 evaluates decision utility before adding trailers. It measures a
  staged local funnel: explicit Pick, confirmed viewing, and optional
  satisfaction.
- A recommendation session begins when active Home shows a usable set, spans
  related Detail navigation and additional observed sets, counts foreground
  time only, and closes an undecided attempt after 30 minutes of inactivity.
- One Pick is active and may be replaced or cancelled. Pick changes no watched,
  reaction, Taste Profile, Watchlist, availability, eligibility, or Decision
  Set state.
- A Pick with unavailable session timing remains valid but is excluded from
  time-to-decision rather than reported as zero.
- Viewing confirmation becomes eligible on return to Home at least 12 hours
  after Pick. `Not yet` postpones for 24 hours; after three postponements the
  pending confirmation remains accessible from `My movies` without automatic
  prompts.
- Confirmed viewing establishes watched plus durable PickOne provenance before
  an optional four-reaction satisfaction step. Historic satisfaction is a
  snapshot and is not rewritten by later reaction edits.
- `My movies` presents confirmed provenance as a compact line of text,
  separately from reaction, and provides a compact pending-confirmations
  section. Direct rating or `Already watched` without Pick creates no
  provenance.
- Completed pilot-measurement sessions remain local and are retained for 180
  days. Settings provides `Pilot insights`, local export, and deletion of
  measurement only; provenance and every existing user-state repository remain
  independent.
- Milestone 8 localizes every new or modified surface in English and Spanish.
  Whole-app localization is deferred to Milestone 9.
- Trailers, visual long-search feedback, and explicit incorrect-availability
  feedback are outside Milestone 8. The accepted compact Pick pill replaces
  the later icon-only proposal and removes its coach-mark requirement.
  `Didn't like it` remains satisfaction evidence, never provider-data feedback.
- Future remote analytics may consume typed semantic local events through an
  asynchronous vendor-neutral boundary, but local state remains authoritative
  and Milestone 8 adds no outbox, analytics SDK, or generic tracking API.

## Open Product Questions

No product question remains open for Milestone 8. Future milestones must still
resolve their own deferred behavior rather than infer it from this scope.

## Related Documents

- [`docs/product/product-language-glossary.md`](docs/product/product-language-glossary.md)
  defines canonical cross-cutting product and engineering language.
- [`docs/milestones/milestone-8-pilot-measurement.md`](docs/milestones/milestone-8-pilot-measurement.md)
  defines the bounded Pick, confirmation, provenance, and local-measurement
  delivery.
- [`docs/decisions/adr-015-local-decision-measurement-and-provenance.md`](docs/decisions/adr-015-local-decision-measurement-and-provenance.md)
  defines the separate authorities, persistence, reconciliation, privacy, and
  future delivery boundary.
- [`docs/milestones/milestone-7-continuous-taste-learning.md`](docs/milestones/milestone-7-continuous-taste-learning.md)
  is the accepted executable specification for continuous taste learning,
  unified movie state, and the remote calibration catalog.
- [`docs/decisions/adr-012-unified-local-viewer-movie-state.md`](docs/decisions/adr-012-unified-local-viewer-movie-state.md)
  defines the unified local state, persistence, migration, and recovery model.
- [`docs/decisions/adr-013-remote-calibration-catalog.md`](docs/decisions/adr-013-remote-calibration-catalog.md)
  defines catalog resolution with exact-flow snapshot freezing.
- [`docs/decisions/adr-018-tmdb-calibration-catalog.md`](docs/decisions/adr-018-tmdb-calibration-catalog.md)
  defines how the calibration catalog is built from TMDB.
- [`docs/milestones/milestone-6-three-for-tonight.md`](docs/milestones/milestone-6-three-for-tonight.md)
  is the completed implementation specification for the deterministic Decision
  Engine and persistent Home set.
- [`docs/decisions/adr-011-deterministic-decision-engine-v1.md`](docs/decisions/adr-011-deterministic-decision-engine-v1.md)
  defines eligibility and persistence of recommendations.
- [`docs/decisions/adr-019-genre-and-theme-taste-engine.md`](docs/decisions/adr-019-genre-and-theme-taste-engine.md)
  defines how genres and themes score, select, and explain recommendations.
- [`docs/decisions/adr-020-mood-for-tonight.md`](docs/decisions/adr-020-mood-for-tonight.md)
  defines the mood chosen for one night, its filter, and the wider search.
- [`docs/milestones/milestone-5-viewer-profile-onboarding.md`](docs/milestones/milestone-5-viewer-profile-onboarding.md)
  is the completed specification and implementation record for viewer-profile
  onboarding.
- [`docs/decisions/adr-010-local-viewer-profile-and-dynamic-context.md`](docs/decisions/adr-010-local-viewer-profile-and-dynamic-context.md)
  defines its accepted persistence and dynamic availability-context
  architecture.
- [`docs/milestones/milestone-4-availability-foundation.md`](docs/milestones/milestone-4-availability-foundation.md)
  is the completed specification and record for availability behavior.
- [`docs/decisions/adr-009-availability-boundary-verification.md`](docs/decisions/adr-009-availability-boundary-verification.md)
  defines the availability architecture boundary and verification policy.
- [`docs/product/product-roadmap.md`](docs/product/product-roadmap.md) tracks
  delivery sequence.
- [`docs/product/improvement-backlog.md`](docs/product/improvement-backlog.md)
  tracks accepted and proposed work.
- [`docs/process/agent-delivery-model.md`](docs/process/agent-delivery-model.md)
  defines how product decisions become implementation specifications.
- [`docs/recommendation/recommendation-strategy-v1.md`](docs/recommendation/recommendation-strategy-v1.md)
  preserves the earlier Ask-first reasoning work and remains useful where it
  does not conflict with this definition.
- [`docs/product/conversational-recommendation-mvp.md`](docs/product/conversational-recommendation-mvp.md)
  records the existing stubbed Ask milestone rather than the target product.
