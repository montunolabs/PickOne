# ADR-021 — YouTube Trailers

## Status

Accepted on 2027-01-02 by the Product Owner.

## Context

Movie Detail plays trailers in the place of its header image
([`PRODUCT.md`](../../PRODUCT.md)). TMDB links trailers on YouTube. YouTube's rules
forbid playing its videos in another player, drawing anything over its player, and
playing without an action of the viewer. They also require the app to identify
itself.

## Decision

**Source.** The detail request asks TMDB for the videos too, so there is no extra
request. `MovieTrailerMapper` keeps YouTube trailers and picks by language (the
app's, then English), country, official, and newest.

**Player.** `TrailerPlayer` shows YouTube's own player in a web view that exists
only while the trailer is open. The page's address is the bundle ID, which is how
YouTube identifies an app. Cookies live in memory and go with the web view.

**Nothing over the player.** It sits below the navigation bar and outside the
scrolling page. The loading indicator is in the web page, behind the player.
Opening the feedback panel, or leaving Detail, closes the trailer.

**Going back.** While a trailer is open, only the screen's edge and the arrow go
back. Otherwise dragging the video's time bar left the screen.

**Failure.** An error from YouTube, no connection, or 15 seconds without a player
closes it and offers to open the video in YouTube.

## Consequences

- YouTube draws its controls and logo over the video, may show ads, and decides
  whether subtitles appear. PickOne cannot change that.
- The iOS 27.0 simulator loads the player but does not play: YouTube sends AV1 or
  VP9, which it cannot decode. Check playback on an iPhone.
- The privacy policy and the App Store privacy answers must cover YouTube before
  version 1.1 is published.
