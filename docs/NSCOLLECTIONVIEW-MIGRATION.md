# Migration: IKImageBrowserView → NSCollectionView

The next milestone after the dependency modernization (see
[MODERNIZATION.md](MODERNIZATION.md)). This is what stands between a clean
native build and a *usable* app.

## Why

The GIF grid is `IKImageBrowserView` — deprecated since macOS 10.14,
OpenGL-backed, and it computes `inf`/`NaN` cell geometry on macOS 26 /
Apple Silicon, hard-crashing on first draw
(`CALayerInvalidGeometry — CALayer position contains NaN`). It also performs
async thumbnail download + caching internally, so replacing it means
rebuilding that too.

## Locked decisions

- **Programmatic setup** (not XIB-authored). Keep the existing
  `NSScrollView`/`NSClipView` in `MainMenu.xib`; build the `NSCollectionView`
  + flow layout + item registration in code (`awakeFromNib`). Avoids fragile
  hand-editing of Interface Builder collection-view XML.
- **Static thumbnails** in grid cells (match current behavior). Animation stays
  in the detail pane only. In-grid animation can come later.

## What IKImageBrowserView currently provides (preserve all of this)

1. **Async thumbnail load + cache** from `GIF.imageRepresentation` (an `NSURL`),
   keyed by `imageUID`. ← biggest net-new work.
2. **Single selection** (`allowsMultipleSelection=NO`, `allowsEmptySelection=NO`)
   driving the detail WebView in `imageBrowserSelectionDidChange:`.
3. **Programmatic select index 0** when new GIFs stream in.
4. **Arrow-key navigation** (built into IKImageBrowserView; built into
   NSCollectionView too).
5. **Cmd shortcuts + `copy:`** (`ORImageBrowserView keyDown:`): Cmd+B open,
   Cmd+O context, Cmd+S download, Cmd+Shift+C markdown.
6. **Right-click context menu** (`cellWasRightClickedAtIndex:` →
   `ORGIFRightClickMenuMaker`).
7. **Aspect-fit rendering + selection border** (`ORImageBrowserCell`).
8. **Zoom 0.30** (≈ fixed thumbnail size).
9. **Infinite scroll** — already external via `NSScrollView` clip-bounds
   notifications (`ORGIFController myTableClipBoundsChanged:`); carries over
   mostly unchanged.

## Target architecture

| New | Replaces | Responsibility |
|---|---|---|
| `ORGIFGridView : NSCollectionView` | `ORImageBrowserView` | keyDown shortcuts, `copy:`, right-click `menuForEvent:`; keeps `gifDelegate` protocol |
| `ORGIFCollectionViewItem : NSCollectionViewItem` | `ORImageBrowserCell` | one cell: `NSImageView` (aspect-fit) + selection ring |
| `ORThumbnailLoader` | IKImageBrowserView's internal loader | URLSession fetch + `NSCache` keyed by `imageUID`; **fix the `&amp;` unescape here** |
| `NSCollectionViewFlowLayout` | `zoomValue` | item size matching the old ~0.3 zoom |
| Data source/delegate methods in `ORGIFController` | the 5 IK datasource/delegate methods | thin remap to `_currentSource` |

`GIF` keeps `imageRepresentation` (thumbnail URL; also used by the detail HTML)
and `imageUID` (cache key); drop `imageRepresentationType` and the
`IKImageBrowserNSURLRepresentationType` / ImageKit import.

## File-by-file change map

- **New:** `ORGIFGridView.{h,m}`, `ORGIFCollectionViewItem.{h,m}`,
  `ORThumbnailLoader.{h,m}` — and wire into `GIFs.xcodeproj` (`.m` files into
  the Sources build phase; see the scripted-wiring approach used for the GIFKit
  fold-in if doing it by hand).
- **`ORGIFController.{h,m}`:** outlet `IKImageBrowserView* → NSCollectionView*`;
  replace the 5 IK datasource/delegate methods
  (`numberOfItemsInImageBrowser:`, `itemAtIndex:`, `cellWasRightClickedAtIndex:`,
  `imageBrowserSelectionDidChange:`) with `NSCollectionViewDataSource` /
  `NSCollectionViewDelegate`; selection via `selectionIndexPaths`; drop the grid's
  `<Quartz/Quartz.h>` dependency.
- **`ORImageBrowserView.{h,m}`:** delete. Move the `ORImageBrowserViewDelegate`
  protocol into the new grid header. `ORImageBrowserCell` deleted.
- **`GIFKit/GIF.{h,m}`:** drop `imageRepresentationType` + ImageKit import.
- **`MainMenu.xib`:** only change is the `collectionView` outlet target;
  scroll/clip view stay (the collection view is created in code).

## Phased plan (tracer-bullet: something on screen ASAP)

1. **Thumbnails on screen.** `NSCollectionView` + item + `ORThumbnailLoader`,
   data source reads `_currentSource`. Reddit default source renders a
   scrollable thumbnail grid. *Proves the crash is gone and loading works.*
2. **Selection → detail.** Wire `selectionIndexPaths` into the existing
   `imageBrowserSelectionDidChange:` logic; restore select-index-0-on-new-data;
   arrow keys.
3. **Interactions.** Cmd shortcuts, `copy:`, right-click menu.
4. **Polish.** Item size/zoom parity, selection ring, infinite-scroll hookup,
   empty/loading states.
5. **Delete** `ORImageBrowserView`/`Cell` + ImageKit imports; rebuild and run
   all four sources (Reddit / Tumblr / Giphy / Starred).

## Risks & gotchas

- **Cell reuse + async thumbnails**: tag each load by index path so a recycled
  cell doesn't show a stale image.
- **Sandbox**: fine — `network.client` already granted.
- **Adjacent, out of scope**: the detail pane is a legacy `WebView` (deprecated,
  → `WKWebView`). Works today; defer.

## Effort

~1–2 focused days, front-loaded into Phase 1 (most of the new code). Phases 2–4
are largely remapping existing logic.

## Suggested approach when resuming

Branch off `modernize-apple-silicon` (e.g. `feature/nscollectionview-grid`) so
the grid rewrite stays a reviewable unit. Start with Phase 1.
