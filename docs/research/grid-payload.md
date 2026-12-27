# HomeGrid device payload — what's still needed

HomeGrid is the one app whose device path is **not** linkable from an existing,
verified engine. AnimSpeed reuses Fluidity's proven animation-speed apply, and
Flagstone's read path is a non-destructive sandbox-token issue. HomeGrid instead
has to change SpringBoard's **icon-list and dock grid geometry** at runtime,
and no vendored engine ships a verified payload for that on `24A446`.

This note scopes the remaining work so the next session can do it in the right
order — offline first, device last — instead of guessing.

## Mechanism (what the payload must do)

The home grid and the dock each derive their layout from a model's `gridSize`
(rows × columns). Changing the count is: find the live model object, write the
new `gridSize`, and make the layout re-fit.

- **Dock** — lower risk, applies live. Set the dock model's `gridSize` column
  count to `dockIcons`, then nudge the dock list view to re-fit. No respring.
- **Home grid** — higher risk, resprings. Set the root icon-list model's
  `gridSize` to `homeColumns` **only on already-placed root list models**, then
  respring. On iOS 17+ the stock root grid is not restored live, so the only
  revert is respring/reboot.

### The hang pitfall (why no blind write)

An **unplaced** icon-list model reports a sentinel `32767 × 32767` grid. iOS 27
walks the grid cell by cell; pointing a relayout at that sentinel model makes
SpringBoard walk ~10⁹ cells and hang (requiring a force-reboot). The payload
must enumerate models and skip any whose `gridSize` is the sentinel. This is
exactly why `DeviceBackend.canApply` is `false` and nothing is written blind.

## What's unknown and how to get it (offline, before any device run)

The missing pieces are **userspace** offsets, found by analyzing the `24A446`
dyld shared cache (SpringBoard + its frameworks) — **not** a kernelcache
patchfind. Needed:

1. The class and ivar that hold the root icon-list `gridSize`
   (`SBIconListModel` / its grid-layout configuration) and the dock model's
   equivalent, for `24A446` arm64e.
2. How the live root list models are reachable from a RemoteCall entry point
   (which SpringBoard singleton → controller → model array).
3. The relayout / re-fit selector to invoke after the write so the change shows
   without a full respring (dock), and the respring trigger for the home grid.
4. The exact representation of `gridSize` (packed struct vs. two ints) and the
   sentinel test to skip unplaced models.

Tools: symbolicate the shared cache; cross-reference the open-source tweak
references (Atria, SBTweaker) for the class/selector names, then confirm the
offsets against the actual `24A446` binaries. Record them in a
`grid_profile_24a446.h` the way Terminus records its kernel `target_profile`.

## Order of operations (do not skip)

1. **Offline**: recover the offsets above from the `24A446` shared cache;
   write them into a profile header; dry-run the enumeration logic against a
   dump so the sentinel-skip is proven on paper.
2. **Vendor** the Fluidity RemoteCall engine (same krw+kaslr+duo set AnimSpeed
   uses) and write an original `HomeGridBridge` that enumerates placed models,
   skips the sentinel, writes `gridSize`, and re-fits — gated behind an explicit
   "offsets verified" flag that defaults off.
3. **Device, with the owner present**: backup + Find My on. Dock first (live,
   reversible by setting it back). Home grid only after the dock path is
   confirmed, accepting a respring. Keep a reboot path ready.

Until step 1 produces verified offsets, `DeviceBackend.apply` stays gated and
throws. Never write a grid payload with guessed offsets.
