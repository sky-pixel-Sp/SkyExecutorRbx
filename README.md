# SkyExecutorRbx

**SkyExecutorRbx** is a Windows x64 desktop companion for configuring and exporting a controlled Flight Lab package for Roblox Studio.

> This is not a Roblox client executor. It does not inject code into the Roblox process, modify game memory, evade anti-cheat, or enable flight in unrelated public experiences. Flight runs only in experiences where the owner/developer installs the included scripts.

## Current implementation

- WPF desktop application targeting .NET 10 for Windows x64.
- Dark dashboard UI with Overview, Flight Lab, Keybinds, and Studio Setup pages.
- Editable hotkeys: toggle, forward, backward, left, right, ascend, descend, and position lock.
- Configurable speed (10–160 studs/second), persisted in the local user profile.
- Exporter generates a ZIP containing a client LocalScript, server Script, and install guide.
- Server-side allowlist checks for published experiences; an empty User ID allows Studio testing only.
- Server validates movement vectors and enforces the configured speed limit.
- GitHub Actions builds a self-contained Windows x64 app and Inno Setup installer, then uploads them as an artifact.

## Flight controls (defaults)

| Action | Key |
|---|---|
| Toggle flight | Q |
| Forward / backward | W / S |
| Left / right | A / D |
| Ascend / descend | Space / Left Ctrl |
| Hold-position lock | L |

All keys can be rebound from the desktop UI. Duplicate bindings are rejected.

## Install into your Roblox experience

1. Open a Roblox experience you own or are authorized to modify in Roblox Studio.
2. Run SkyExecutorRbx and open **Studio Setup**.
3. Leave Roblox User ID blank for Studio-only testing. To enable a published experience, enter the numeric User ID of the account that should be allowed to fly.
4. Export the package from the app.
5. Create a Script in ServerScriptService and paste SkyFlightServer.server.lua.
6. Create a LocalScript in StarterPlayer > StarterPlayerScripts and paste SkyFlightClient.client.lua.
7. Test with Play in Roblox Studio. Press Q to toggle flight and L to hold/resume position (unless you changed the keys).

For multi-map experiences, install both scripts in every place/map that should support Flight Lab. A standalone desktop app cannot force changes into arbitrary games that have not integrated it.

## Build and test

The GitHub Actions workflow at .github/workflows/windows-build.yml runs on pushes to main, pull requests, and manual dispatch. It builds and validates the WPF app, publishes a self-contained win-x64 build, creates SkyExecutorRbx-Setup.exe, and uploads the installer plus portable executable as SkyExecutorRbx-Windows-x64.

The checks cover default settings, duplicate keybind rejection, speed bounds, User ID validation, ZIP contents, and generated script configuration.

## Technology

- C# / .NET 10 / WPF
- Roblox Luau
- Roblox LinearVelocity and AlignOrientation constraints
- GitHub Actions + Inno Setup

## UI inspiration

The settings navigation and panel structure are adapted from the 21st.dev Settings Card with Sidebar pattern by cnippet-dev; the application itself is implemented in native WPF.
