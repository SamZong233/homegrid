# Live apply path (Home Screen columns + Dock capacity)

This is why `DeviceBackend.canApply` is `false` until the owner wires the
RemoteCall engine and verifies the exact icon-model classes on hardware, and the
sequence the apply path runs once wired. **Nothing here is tried blind on a live
device — the Home-grid relayout can hang SpringBoard.**

## Scope

Targets the iOS 27 range Terminus covers (build major 24). The iOS 26 /
DarkSword wave is out of scope and fails closed. Live apply admits only verified
build profiles (`iPhone19,2/24A446`, `iPhone19,4/24A94425`).

## The engine this reuses

`demo/app/remotecall.m` (in the Terminus tree): after KASLR + KRW it takes over
a SpringBoard thread and runs `rc_session_call` (C functions) / `rc_msg` (ObjC
messages) there, one clean apply per boot. Not vendored in this standalone repo.

## Mechanism (grounded against iOS 26/27 references)

Studied, not copied: `moderntweaks/Atria` (iOS 27) and `kolbicz/SBTweaker`
(MIT, iOS 15+).

### Dock — applies live (lower risk)

Dock capacity is the **dock model's `gridSize`**. Set it to `dockIcons`, then
let the dock list view re-fit; the change applies in place without a respring.
(iOS 26+ note: `-[SBFloatingDockView backgroundView]` no longer exists — don't
reach for it.)

### Home grid — resprings (higher risk)

The Home Screen column/row count lives on the icon **model** `gridSize`
(`SBIconListModel` / `SBHIconModel`, via `SBHIconManager
listGridSizeForFolderClass:`). On iOS 17+ the list models are **built with the
grid at launch**, so:

- Set `gridSize` to `homeColumns` on the already-placed root list models, then
  **respring** to rebuild the layout cleanly.
- The stock root grid is **not** restored live on iOS 17+; revert is a respring
  / reboot.

### THE PITFALL — do not relayout an unplaced model

An **unplaced** `SBIconListModel` reports a **32767 × 32767** grid, and iOS 27
walks the grid **cell by cell**. A relayout that touches such a model **hangs
SpringBoard** (observed on icon lift). A fixed-icon relocation whose range
doesn't fit the grid trips a SpringBoardHome assertion.

Rule: only ever set `gridSize` on **placed** root list models; provide bounded
stand-ins for unplaced models; never let a model report an unbounded grid; skip
a relocation that doesn't fit.

## Apply sequence (once the engine is linked)

```
1. rc_run()                      // KASLR -> KRW -> own a SpringBoard thread
2. if dockIcons != 4:
     set dock model gridSize = dockIcons; re-fit the dock list view   // live
3. if homeColumns != 4:
     for each PLACED root SBIconListModel (never an unplaced one):
       set gridSize.columns = homeColumns
     respring                                                         // rebuild
4. report applied; refuse further applies until reboot.
```

## Decision

`DeviceBackend.apply` is a gated stub that throws until the engine is linked and
the classes are confirmed on `iPhone19,2/24A446`. `canApply` stays `false`;
`PreviewBackend` exercises the whole UI in the Simulator. Do the Dock first
(live, reversible), gate the Home grid behind an explicit warning and a
respring. Never report "applied" until the owner confirms it on the device.
