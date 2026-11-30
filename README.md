# SkyExecutorRbx

SkyExecutorRbx is a Windows desktop companion for configuring and exporting an authorized Roblox Studio Flight Lab package.

> This project does not inject into Roblox, modify the Roblox client, bypass anti-cheat, or enable flight in unrelated public experiences. Flight works only in experiences where the owner/developer installs the included Studio package.

## Planned delivery

- Windows x64 desktop app with configurable flight controls and lock/hold mode.
- Rebindable hotkeys and persistent local settings.
- Roblox Studio package export for projects you own or are authorized to modify.
- GitHub Actions build and test pipeline producing a Windows installer.

## Universal-map scope

The same package can be reused across places/maps in an experience you own, after it is installed in each place that should support it. It cannot be forced into arbitrary games that have not integrated the package.

## Build

The CI workflow builds the WPF app on a Windows runner and publishes a self-contained Windows x64 installer artifact.
