# Advertisement

A compact UIKit launch overlay for an iOS app, built as a Theos tweak.

## What it does

- Shows two Discord server cards once when the host app becomes active after launch.
- Requests each invite from Discord's public API on every app launch:
  - `GET https://discord.com/api/v10/invites/dwKnP54TxC?with_counts=true`
  - `GET https://discord.com/api/v10/invites/Kr2pvPfEUR?with_counts=true`
- Uses the returned guild name, guild icon and count fields. Icons are loaded from Discord's CDN at runtime.
- Persists the last successful server name, member counts and icon in the host app's `Library/Application Support/Advertisement` directory.
- Displays the saved snapshot immediately on the next launch, then refreshes it from Discord in the background. Failed or offline requests leave the saved snapshot visible.
- Displays the server attribution, name, `Members` and `Online` values.
- Tapping a server copies its invite URL and opens the invite through iOS, allowing Discord's Universal Link handling to take over when available.
- The centered Close control dismisses the overlay and returns focus to the host app.

No member totals, server names or icon URLs are baked into the UI. The fallback names are used only before the first successful fetch. Cached data remains visible when a later request fails.

**Count note:** Discord's public invite API exposes these as `approximate_member_count` and `approximate_presence_count`. The tweak fetches and displays the current values returned by Discord; the endpoint itself does not provide an exact member census. See [Discord's Get Invite documentation](https://discord.com/developers/docs/resources/invite#get-invite).

## Compatibility

- Deployment target: iOS 12.0+
- Architecture: arm64 (64-bit)
- Uses UIKit/Foundation APIs and availability-checks the iOS 13 scene-window API.
- The arm64-only build avoids the newer arm64e ABI split that can prevent compatibility with older iOS releases.

The tweak is intended to be injected into the target app's IPA and the IPA must be re-signed after injection. The plist filter is broad; for a system-wide jailbreak installation, narrow `Advertisement.plist` to the intended bundle identifier to avoid loading it in unrelated apps. The runtime skips Apple system bundle identifiers.

## Build

Pushes to `main` that change `Advertisement/**` or the workflow file run the GitHub Actions build.

The workflow installs Theos on a macOS runner, compiles the tweak and uploads:

- `Advertisement.dylib`
- `Advertisement.plist`

The artifact is named `Advertisement-iOS-arm64`.

To build locally with Theos installed:

```sh
cd Advertisement
make clean all FINALPACKAGE=1
```

## Project files

- `Makefile` — Theos target and framework configuration.
- `Tweak.xm` — launch observer, overlay UI, Discord API and image requests.
- `Advertisement.plist` — injection filter.
- `../.github/workflows/build.yml` — CI build and artifact upload.
