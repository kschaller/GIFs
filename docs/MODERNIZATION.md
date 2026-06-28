# GIFs — Apple Silicon Modernization

Status and working notes for the effort to bring this ~decade-old app to
native Apple Silicon. Pick-up guide for resuming the work.

Branch: `modernize-apple-silicon` (off `master`).

## Goal

The app shipped as Intel-only (x86_64) and ran under Rosetta 2; Apple's
deprecation of Rosetta prompted this work. The objective is a **native arm64
build with no third-party runtime dependencies and no CocoaPods**, then a
usable app on modern macOS.

## What's done (committed: `fab5be2`)

All on branch `modernize-apple-silicon`. The app **builds natively as arm64**
with zero third-party dependencies.

- **CocoaPods removed entirely.** Deleted `Podfile`/`Podfile.lock`/`Gemfile`/
  `Gemfile.lock`/`Makefile` and the `.xcworkspace`; stripped all Pods objects
  from `GIFs.xcodeproj`. Build directly from the `.xcodeproj`.
- **Build settings modernized:** `ARCHS = $(ARCHS_STANDARD)` (includes arm64),
  `MACOSX_DEPLOYMENT_TARGET = 11.0`, `SWIFT_VERSION = 5.0`.
- **GIFKit folded in.** The former `GIFKit` pod's sources now live in
  `objc/GIFs/GIFKit/` and compile in the app target. (The separate
  `~/git/GIFKit` fork is no longer needed.)
- **AFNetworking → URLSession.** New `ORGIFNetworkClient` (small JSON client);
  rewrote the 3 GIFKit network models + `ORSourcesController`,
  `ORTumblrController`, `ORGIFActionsController`. Endpoints upgraded to HTTPS;
  a real `User-Agent` is sent (Reddit now rejects default agents).
- **Twitter feature removed.** The defunct STTwitter "post a GIF" path,
  methods, menu items, and keyboard shortcuts are gone (the system share-sheet
  menu is untouched).
- **StandardPaths → `NSFileManager+ORPaths`** (replicates `pathForPrivateFile:`).
- **cocoapods-keys → `GIPHY_API_KEY` build setting** read from `Info.plist`.
- **Swift migrated to Swift 5** (4 files), preserving all XIB/ObjC selectors.

## What works / what doesn't (verified by running it)

Confirmed by launching the built app on macOS 26 / Apple Silicon:

- ✅ Native arm64 launch; AppKit + XIB load; no Rosetta.
- ✅ **Networking validated against live APIs** — the app actually fetched GIF
  data from Reddit through the new URLSession code (JSON parsed, models built).
- ✅ Sandbox entitlements correct (`network.client`, user-selected files).
- ❌ **Crashes when the GIF grid draws.** Not our code — the grid is
  `IKImageBrowserView` (deprecated, OpenGL-backed ImageKit), which produces
  `inf`/`NaN` cell geometry on modern macOS:
  `CALayerInvalidGeometry — CALayer position contains NaN`. See
  [NSCOLLECTIONVIEW-MIGRATION.md](NSCOLLECTIONVIEW-MIGRATION.md) — replacing it
  is the next milestone.
- Minor: Reddit returns HTML-escaped thumbnail URLs (`&amp;`) that aren't
  unescaped, so thumbnails 404. Will be fixed inside the new thumbnail loader.

## Build & run locally

No bootstrap step anymore — no `pod install`, no Ruby. Just open
`objc/GIFs.xcodeproj` in Xcode and build, **or** from the command line:

```bash
cd objc

# Build (CI-style, no signing)
xcodebuild -project GIFs.xcodeproj -target GIFs -configuration Debug \
  -arch arm64 build CODE_SIGNING_ALLOWED=NO

# Build a runnable, ad-hoc-signed app (the sandbox needs a signature to launch)
xcodebuild -project GIFs.xcodeproj -target GIFs -configuration Debug -arch arm64 build \
  CODE_SIGN_IDENTITY="-" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=YES DEVELOPMENT_TEAM=""

open build/Debug/GIFs.app      # NB: will currently crash on the grid (see above)
```

### Giphy API key

Giphy search needs a key (Reddit/Tumblr/Starred don't). Set it via the
`GIPHY_API_KEY` build setting — e.g. append `GIPHY_API_KEY=yourkey` to the
`xcodebuild` line, or set it in Xcode's build settings / an `.xcconfig`. It
flows into `Info.plist`'s `GiphyAPIKey` and is read at runtime.

> Heads-up: there is an old **x86_64 v1.0.3** `GIFs.app` installed in
> `/Applications` that shares the bundle id `io.orta.gifs`. `open` by path
> launches the right build, but `tell application "GIFs"` (AppleScript) may
> resolve to the installed one. Launch by full path to be sure.

## Next milestone

Replace `IKImageBrowserView` with `NSCollectionView` — full plan and locked
decisions in [NSCOLLECTIONVIEW-MIGRATION.md](NSCOLLECTIONVIEW-MIGRATION.md).
