# Release workflow

## Status

Accepted — `2027-01-01`. Run by hand from GitHub Actions → **Release** →
**Run workflow**, on `develop`.

## What it does

1. Fails unless the newest `iOS` and `iOS UI journeys` runs passed in full on
   the exact commit. A documentation-only push skips the build steps, so run
   `iOS` by hand on that commit first.
2. Runs the unit tests with the Xcode that builds the published app.
3. Waits for the Product Owner's approval.
4. Archives, signs, and checks the app, then uploads it to TestFlight.
5. Creates the tag `v<version>-build.<build>` and a GitHub pre-release.

It never submits the app for App Review or publishes it. Both stay manual in
App Store Connect.

## Version and build number

- The version is `MARKETING_VERSION` in the Xcode project. Raise it in a PR
  once the previous one is approved: Apple then closes it to new builds.
- The build number is `<run>.<attempt>`, for example `12.1`. The workflow sets
  it, so no commit is needed. Keep the workflow file's name: renaming it
  restarts the count, and Apple refuses a repeated or lower number.

## Signing

Signing is manual, with the local Apple Distribution certificate. Do not switch
to automatic signing in the workflow: Xcode would use its cloud-managed
certificate, and Apple rejects that signature for this team because of the
accents in the holder's name.

`Scripts/build-app-store-ipa.sh` also runs on a Mac that has the certificate. It
builds and checks the app without uploading it.

## Setup

Create the GitHub environment **app-store** in Settings → Environments:

- Required reviewer: the Product Owner.
- Deployment branches: only `develop`.

While the organization uses GitHub Free, required reviewers and environment
secrets exist only in public repositories. Making this repository private
disables them, so choose another protection before changing its visibility.

Add these **environment** secrets, never repository secrets:

| Secret | Content |
| --- | --- |
| `DISTRIBUTION_CERTIFICATE_P12` | The Apple Distribution certificate and its key, as base64 |
| `DISTRIBUTION_CERTIFICATE_PASSWORD` | Password of that `.p12` file |
| `PROVISIONING_PROFILE` | App Store profile for `com.cesarg88.PickOne`, as base64 |
| `APP_STORE_CONNECT_KEY` | Full text of the `.p8` file of an API key with the Developer role |
| `APP_STORE_CONNECT_KEY_ID` | ID of that key |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID shown above the list of keys |
| `TMDB_API_KEY` | The value in the local `Config/Release.xcconfig` |

The profile must be created in the Apple Developer portal with the local
certificate. Xcode refuses its own managed profile for manual signing.

The certificate and the profile expire after one year; the current certificate
ends on `2027-12-30`. Create both again and replace the three related secrets.
If a secret may have leaked, revoke it at Apple or TMDB first, then replace it.
