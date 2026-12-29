# Three for Tonight

Three for Tonight is an iOS app focused on helping people decide what movie to watch, faster.

`PickOne` is the internal codename used in the code and this repository. The app is in a private two-person
pilot and remains under active development.

The canonical product definition, target experience, accepted decisions, and
open product questions live in [`PRODUCT.md`](PRODUCT.md).

The canonical engineering principles, architecture boundaries, quality gates,
and technical-debt policy live in [`ENGINEERING.md`](ENGINEERING.md).

---

## Requirements

- macOS with Xcode 26.4.1+
- iOS 18.0+
- TMDB API key (API Read Access Token)

---

## Setup

See [SETUP.md](SETUP.md) for local configuration, tests, and pilot installation.

After configuring the app, run `make setup` once to install the repository's
versioned formatting and linting hooks. Use `make verify` before handing off a
change or opening a pull request.

---

## Notes

- Debug and Release credentials are injected through ignored xcconfig files.
- Pull requests run formatting and lint checks, secret scanning, and unit tests.
  Static analysis, a Release build, and app-bundle inspection run on `develop`.
- `PickOne Pilot` installs an optimized Release build from Xcode.
- Ask still uses a local recommendation stub; the pilot validates product
  stability, not recommendation quality.
- This project is being developed incrementally and may change significantly over time.
