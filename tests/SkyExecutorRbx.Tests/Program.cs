using System.IO.Compression;
using System.Text;
using SkyExecutorRbx.Services;

var failures = new List<string>();

void Check(bool condition, string name)
{
    if (condition)
        Console.WriteLine($"PASS: {name}");
    else
    {
        Console.WriteLine($"FAIL: {name}");
        failures.Add(name);
    }
}

var defaults = new AppSettings();
Check(SettingsValidator.Validate(defaults, out _), "default configuration is valid");

var duplicate = new AppSettings { ForwardKey = "Q" };
Check(!SettingsValidator.Validate(duplicate, out var duplicateError) &&
      duplicateError.Contains("assigned more than once", StringComparison.Ordinal),
      "duplicate keybinds are rejected");

var invalidSpeed = new AppSettings { FlightSpeed = 999 };
Check(!SettingsValidator.Validate(invalidSpeed, out _), "out-of-range flight speed is rejected");

var invalidCameraTarget = new AppSettings { CameraTargetName = "Bad Name!" };
Check(!SettingsValidator.Validate(invalidCameraTarget, out _), "invalid camera target username is rejected");

var shiftLockConflict = new AppSettings { LockKey = "LeftShift" };
Check(!SettingsValidator.Validate(shiftLockConflict, out var shiftLockError) &&
      shiftLockError.Contains("Shift Lock", StringComparison.Ordinal),
      "camera lock cannot steal Roblox Shift Lock keys");

var invalidUserId = new AppSettings { RobloxUserId = "not-a-number" };
Check(!SettingsValidator.Validate(invalidUserId, out _), "non-numeric Roblox User ID is rejected");

var exportSettings = new AppSettings
{
    FlightSpeed = 72,
    ToggleKey = "F",
    LockKey = "G",
    CameraTargetName = "TargetPlayer",
    RobloxUserId = "123456789"
};

var zipPath = PackageExporter.Export(exportSettings);
Check(File.Exists(zipPath), "package exporter creates a ZIP archive");

using (var archive = ZipFile.OpenRead(zipPath))
{
    var clientEntry = archive.GetEntry("SkyFlightClient.client.lua");
    var serverEntry = archive.GetEntry("SkyFlightServer.server.lua");
    var consoleEntry = archive.GetEntry("SkyServerConsole.client.lua");
    var guideEntry = archive.GetEntry("INSTALL.md");

    Check(clientEntry is not null && serverEntry is not null &&
          consoleEntry is not null && guideEntry is not null,
        "ZIP contains flight client, server authority script, server console client, and guide");

    if (clientEntry is not null)
    {
        using var reader = new StreamReader(clientEntry.Open(), Encoding.UTF8);
        var client = reader.ReadToEnd();
        Check(client.Contains("Enum.KeyCode.F", StringComparison.Ordinal) &&
              client.Contains("Enum.KeyCode.G", StringComparison.Ordinal) &&
              client.Contains("TargetPlayer", StringComparison.Ordinal) &&
              client.Contains("camera.CameraSubject = targetHumanoid", StringComparison.Ordinal) &&
              !client.Contains("UserInputService.MouseBehavior =", StringComparison.Ordinal) &&
              !client.Contains("__TOGGLE_KEY__", StringComparison.Ordinal),
              "exported client script contains camera target, configured keys, and preserves Shift Lock input");
    }

    if (serverEntry is not null)
    {
        using var reader = new StreamReader(serverEntry.Open(), Encoding.UTF8);
        var server = reader.ReadToEnd();
        Check(server.Contains("123456789", StringComparison.Ordinal) &&
              server.Contains("MaxSpeed = 72", StringComparison.Ordinal) &&
              server.Contains("commandRemote.OnServerInvoke", StringComparison.Ordinal) &&
              server.Contains("command == \"walkspeed\"", StringComparison.Ordinal) &&
              !server.Contains("loadstring", StringComparison.OrdinalIgnoreCase) &&
              !server.Contains("__MAX_SPEED__", StringComparison.Ordinal),
              "exported server script includes validated fixed server commands without arbitrary code evaluation");
    }

    if (consoleEntry is not null)
    {
        using var reader = new StreamReader(consoleEntry.Open(), Encoding.UTF8);
        var console = reader.ReadToEnd();
        Check(console.Contains("SkyServerCommand", StringComparison.Ordinal) &&
              console.Contains("status", StringComparison.Ordinal) &&
              !console.Contains("loadstring", StringComparison.OrdinalIgnoreCase),
              "developer console sends fixed commands to the server endpoint");
    }

    if (guideEntry is not null)
    {
        using var reader = new StreamReader(guideEntry.Open(), Encoding.UTF8);
        var guide = reader.ReadToEnd();
        Check(guide.Contains("Shift Lock remain available", StringComparison.Ordinal) &&
              guide.Contains("not arbitrary code execution", StringComparison.Ordinal),
              "installation guide documents Shift Lock and safe server command limits");
    }
}

if (failures.Count > 0)
{
    Console.Error.WriteLine($"{failures.Count} test(s) failed.");
    return 1;
}

Console.WriteLine("All SkyExecutorRbx checks passed.");
return 0;