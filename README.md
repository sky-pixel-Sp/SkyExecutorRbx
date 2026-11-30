# SkyExecutorRbx

**SkyExecutorRbx 0.2.0** is a Windows x64 desktop companion for configuring and exporting an authorized Roblox Studio Flight Lab package.

> This is not a Roblox client executor. It does not inject code into the Roblox process, modify game memory, evade anti-cheat, or enable features in unrelated public experiences. Install the scripts only in experiences you own or are authorized to modify.

## Current implementation

- WPF desktop application targeting .NET 10 for Windows x64.
- Dark dashboard UI with Overview, Flight Lab, Keybinds, and Studio Setup pages.
- Editable hotkeys for flight, movement, vertical movement, and Camera Lock.
- Shift keys are reserved so SkyExecutorRbx does not consume Roblox Shift Lock input.
- Configurable flight speed (10–160 studs/second), saved in the local user profile.
- Camera Lock follows an exact configured Roblox username by switching CameraSubject only. It leaves CameraType and mouse behaviour untouched so the default camera controller and Shift Lock remain available.
- Exporter creates a ZIP containing the Flight LocalScript, server authority Script, server command console LocalScript, and installation guide.
- Server-side allowlist checks for published experiences. When Roblox User ID is empty, the package is Studio-only.
- Server validates movement vectors and enforces the configured flight speed limit.
- In-experience Server Command Console exposes only fixed commands: status, heal, respawn, and walkspeed 8–32. All requests are validated on the server and require an authorized developer User ID (or Studio test mode).
- The server console does not evaluate client-supplied source code and does not include loadstring or arbitrary Luau execution.
- GitHub Actions builds a self-contained Windows x64 app and Inno Setup installer, then uploads them as a workflow artifact.

## Default controls

| Action | Key |
|---|---|
| Toggle flight | Q |
| Forward / backward | W / S |
| Left / right | A / D |
| Ascend / descend | Space / Left Ctrl |
| Camera Lock to configured player | L |

All bindings can be changed from the desktop UI. Duplicate bindings are rejected. Left Shift and Right Shift are reserved for Roblox Shift Lock.

## Camera Lock setup

1. Open Flight Lab in SkyExecutorRbx.
2. Enter the target player's exact Roblox username (not Display Name).
3. Press Export Flight Lab Package.
4. Install the generated client script in the experience as described below.
5. Press L in the experience (or your configured Camera Lock key) to toggle the camera target. Press it again to return to your own character.

Camera Lock changes only the camera subject. It does not switch the camera to Scriptable mode and does not change UserInputService mouse settings.

## Server Command Console

The included in-experience console is a controlled server command interface, not an arbitrary code executor.

| Command | Server-side effect |
|---|---|
| `status` | Returns server status, player count, and flight speed |
| `heal` | Restores the authorized caller's character health |
| `respawn` | Requests a respawn for the authorized caller |
| `walkspeed 8-32` | Sets the authorized caller's WalkSpeed within the allowed range |

The server checks the caller's User ID, validates every argument, and rate-limits requests. The commands operate on the authorized caller's own character; they are not a path to run arbitrary source code on a public server.

## Install into your Roblox experience

1. Open a Roblox experience you own or are authorized to modify in Roblox Studio.
2. Run SkyExecutorRbx and open **Studio Setup**.
3. Enter the numeric Roblox User ID of the developer account allowed to use Flight Lab and Server Command Console. Leave it blank for Studio-only testing.
4. Set the Camera Lock target username on the Flight Lab page if needed.
5. Export the package from the app.
6. Create a Script in ServerScriptService and paste `SkyFlightServer.server.lua`.
7. Create a LocalScript in StarterPlayer > StarterPlayerScripts and paste `SkyFlightClient.client.lua`.
8. Create another LocalScript in StarterPlayer > StarterPlayerScripts and paste `SkyServerConsole.client.lua`.
9. Test with Play in Roblox Studio.

For multi-map experiences, install all three scripts in every place/map where Flight Lab and Server Command Console should be available. A standalone desktop app cannot force changes into unrelated games that have not integrated the package.

## Build and test

The GitHub Actions workflow at `.github/workflows/windows-build.yml` runs on pushes to main, pull requests, and manual dispatch. It builds and validates the WPF app, publishes a self-contained `win-x64` build, creates `SkyExecutorRbx-Setup.exe`, and uploads the installer plus portable executable as `SkyExecutorRbx-Windows-x64`.

Automated checks cover default settings, duplicate keybind rejection, reserved Shift keys, camera target username validation, speed bounds, User ID validation, ZIP contents, camera subject configuration, preserved Shift Lock input, and fixed server command validation.

## Technology

- C# / .NET 10 / WPF
- Roblox Luau
- Roblox LinearVelocity and AlignOrientation constraints
- GitHub Actions + Inno Setup

## UI inspiration

The settings navigation and panel structure are adapted from the 21st.dev Settings Card with Sidebar pattern by cnippet-dev; the application itself is implemented in native WPF.
