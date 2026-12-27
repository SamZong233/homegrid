# HomeGrid

Add a Home Screen icon column (4→5) and a Dock slot (4→5), applied live, on one
owner-operated research device. A small on-screen preview shows the layout
before you apply.

HomeGrid applies through the [Terminus](https://github.com/) RemoteCall engine,
which takes over a SpringBoard thread once per boot — so it applies **once per
boot; reboot to revert**. The Dock change applies live; a Home Screen column
change **resprings** SpringBoard. This is personal, on-device research on
hardware the owner controls and signs for themselves — not for other people's
devices, not for distribution.

## Scope

Targets the iOS 27 range Terminus covers (`iPhone19,2` / iOS 27.0.1 `24A446`,
and `iPhone19,4`). The earlier iOS 26 / DarkSword wave is out of scope.

## Status

- **Simulator:** the full UI, including the layout preview, runs on
  `PreviewBackend` — build, run, and iterate with no exploit.
- **Device:** the live-apply path drives the RemoteCall engine, which is not
  vendored here. `canApply` is `false` and apply is gated until the engine is
  linked and the exact iOS 27 icon-model classes are verified on hardware. The
  Home-grid relayout can hang SpringBoard if done wrong — see
  [`docs/DEVICE.md`](docs/DEVICE.md) for the mechanism and the pitfall.

## Screenshots

Running in the iOS 27.0 Simulator (iPhone 18 Pro) on `PreviewBackend`, with the
live layout preview:

![HomeGrid](docs/screenshots/homegrid.png)

## Build

```sh
xcodegen generate
xcodebuild -scheme HomeGrid -destination 'generic/platform=iOS Simulator' build
```

The owner signs and installs the device build themselves. Nothing auto-installs,
and nothing is reported "applied" until confirmed on the device.

## Layout

See [`docs/SPEC.md`](docs/SPEC.md) for the module manifest and the view contract.

## Licence

GPL-3.0, matching the Terminus KRW backend it builds on. The grid mechanism is
informed by community tweaks (`moderntweaks/Atria`, `kolbicz/SBTweaker`);
behaviour studied, source not copied — this code is original.
