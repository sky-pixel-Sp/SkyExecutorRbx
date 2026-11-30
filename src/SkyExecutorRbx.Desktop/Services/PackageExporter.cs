using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Text;

namespace SkyExecutorRbx.Services;

public static class PackageExporter
{
    public static string Export(AppSettings settings)
    {
        if (!SettingsValidator.Validate(settings, out var error))
            throw new InvalidOperationException(error);

        var documents = Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments);
        var exportRoot = Path.Combine(documents, "SkyExecutorRbx");
        var packageDirectory = Path.Combine(exportRoot, "RobloxPackage");
        Directory.CreateDirectory(packageDirectory);

        var client = ReadEmbedded("SkyExecutorRbx.Assets.SkyFlight.client.lua");
        var server = ReadEmbedded("SkyExecutorRbx.Assets.SkyFlight.server.lua");
        var serverConsole = ReadEmbedded("SkyExecutorRbx.Assets.SkyServerConsole.client.lua");

        client = Replace(client, "__TOGGLE_KEY__", settings.ToggleKey);
        client = Replace(client, "__FORWARD_KEY__", settings.ForwardKey);
        client = Replace(client, "__BACKWARD_KEY__", settings.BackwardKey);
        client = Replace(client, "__LEFT_KEY__", settings.LeftKey);
        client = Replace(client, "__RIGHT_KEY__", settings.RightKey);
        client = Replace(client, "__ASCEND_KEY__", settings.AscendKey);
        client = Replace(client, "__DESCEND_KEY__", settings.DescendKey);
        client = Replace(client, "__LOCK_KEY__", settings.LockKey);
        client = Replace(client, "__TARGET_USERNAME__", settings.CameraTargetName.Trim());

        var allowedIds = string.IsNullOrWhiteSpace(settings.RobloxUserId)
            ? string.Empty
            : settings.RobloxUserId.Trim();
        server = Replace(server, "__ALLOWED_USER_IDS__", allowedIds);
        server = Replace(server, "__MAX_SPEED__", settings.FlightSpeed.ToString(CultureInfo.InvariantCulture));

        File.WriteAllText(Path.Combine(packageDirectory, "SkyFlightClient.client.lua"), client, new UTF8Encoding(false));
        File.WriteAllText(Path.Combine(packageDirectory, "SkyFlightServer.server.lua"), server, new UTF8Encoding(false));
        File.WriteAllText(Path.Combine(packageDirectory, "SkyServerConsole.client.lua"), serverConsole, new UTF8Encoding(false));
        File.WriteAllText(Path.Combine(packageDirectory, "INSTALL.md"), BuildInstallGuide(settings), new UTF8Encoding(false));

        var zipPath = Path.Combine(exportRoot, "SkyExecutorRbx-RobloxPackage.zip");
        if (File.Exists(zipPath))
            File.Delete(zipPath);

        ZipFile.CreateFromDirectory(packageDirectory, zipPath);
        return zipPath;
    }

    private static string ReadEmbedded(string resourceName)
    {
        using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream(resourceName)
            ?? throw new InvalidOperationException($"Required package resource not found: {resourceName}");
        using var reader = new StreamReader(stream, Encoding.UTF8);
        return reader.ReadToEnd();
    }

    private static string Replace(string source, string token, string value) =>
        source.Replace(token, value, StringComparison.Ordinal);

    private static string BuildInstallGuide(AppSettings settings)
    {
        var liveAccess = string.IsNullOrWhiteSpace(settings.RobloxUserId)
            ? "Studio-only: live server commands and flight are disabled unless a developer User ID is configured."
            : $"Authorized Roblox User ID: {settings.RobloxUserId.Trim()}.";

        var cameraTarget = string.IsNullOrWhiteSpace(settings.CameraTargetName)
            ? "Set an exact target username in the desktop app before exporting if you want Camera Lock."
            : $"Camera Lock target username: {settings.CameraTargetName.Trim()}.";

        return string.Join(Environment.NewLine, new[]
        {
            "# SkyExecutorRbx Flight Lab",
            "",
            "## Installation",
            "",
            "1. Open a Roblox experience that you own or are authorized to modify in Roblox Studio.",
            "2. In Explorer, open ServerScriptService.",
            "3. Create a Script named SkyFlightServer and paste SkyFlightServer.server.lua.",
            "4. In Explorer, open StarterPlayer > StarterPlayerScripts.",
            "5. Create a LocalScript named SkyFlightClient and paste SkyFlightClient.client.lua.",
            "6. Create another LocalScript named SkyServerConsole and paste SkyServerConsole.client.lua.",
            $"7. Press {settings.ToggleKey} to toggle flight. Press {settings.LockKey} to toggle Camera Lock.",
            "",
            "## Camera Lock and Shift Lock",
            "",
            cameraTarget,
            "Camera Lock changes CameraSubject only. It leaves CameraType and UserInputService mouse settings untouched so the default Roblox camera controller and Shift Lock remain available.",
            "",
            "## Server command console",
            "",
            "The in-experience SERVER button opens a developer console. The server executes only these fixed commands: status, heal, respawn, and walkspeed 8-32.",
            "The server validates every request and checks the configured Roblox User ID allowlist (or Studio test mode). This is not arbitrary code execution and does not evaluate client-supplied Luau.",
            "",
            "## Controls",
            "",
            $"- Toggle flight: {settings.ToggleKey}",
            $"- Camera Lock: {settings.LockKey}",
            $"- Forward / backward: {settings.ForwardKey} / {settings.BackwardKey}",
            $"- Left / right: {settings.LeftKey} / {settings.RightKey}",
            $"- Ascend / descend: {settings.AscendKey} / {settings.DescendKey}",
            $"- Maximum configured speed: {settings.FlightSpeed}",
            "",
            "## Access control",
            "",
            liveAccess,
            "The server script validates requests and clamps movement speed. Do not remove its authorization check from a published experience.",
            "",
            "## Multi-map use",
            "",
            "Install all three scripts in every place/map within your own experience where Flight Lab and Server Console should be available. This package cannot enable features in unrelated Roblox games that have not installed it."
        });
    }
}