using System.IO;
using System.Text.Json;

namespace SkyExecutorRbx.Services;

public sealed class AppSettings
{
    public int FlightSpeed { get; set; } = 60;
    public string ToggleKey { get; set; } = "Q";
    public string ForwardKey { get; set; } = "W";
    public string BackwardKey { get; set; } = "S";
    public string LeftKey { get; set; } = "A";
    public string RightKey { get; set; } = "D";
    public string AscendKey { get; set; } = "Space";
    public string DescendKey { get; set; } = "LeftControl";
    public string LockKey { get; set; } = "L";
    public string CameraTargetName { get; set; } = "";
    public string RobloxUserId { get; set; } = "";
}

public static class SettingsStore
{
    private static readonly JsonSerializerOptions JsonOptions = new() { WriteIndented = true };
    public static string SettingsPath { get; } = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "SkyExecutorRbx",
        "settings.json");

    public static AppSettings Load()
    {
        try
        {
            if (!File.Exists(SettingsPath))
                return new AppSettings();

            var json = File.ReadAllText(SettingsPath);
            return JsonSerializer.Deserialize<AppSettings>(json) ?? new AppSettings();
        }
        catch
        {
            return new AppSettings();
        }
    }

    public static void Save(AppSettings settings)
    {
        ArgumentNullException.ThrowIfNull(settings);
        var directory = Path.GetDirectoryName(SettingsPath)!;
        Directory.CreateDirectory(directory);
        File.WriteAllText(SettingsPath, JsonSerializer.Serialize(settings, JsonOptions));
    }
}

public static class SettingsValidator
{
    private static readonly HashSet<string> SupportedKeys = BuildSupportedKeys();

    public static bool Validate(AppSettings settings, out string error)
    {
        ArgumentNullException.ThrowIfNull(settings);

        if (settings.FlightSpeed is < 10 or > 160)
        {
            error = "Flight speed must be between 10 and 160.";
            return false;
        }

        var bindings = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
        {
            ["Toggle"] = settings.ToggleKey,
            ["Forward"] = settings.ForwardKey,
            ["Backward"] = settings.BackwardKey,
            ["Left"] = settings.LeftKey,
            ["Right"] = settings.RightKey,
            ["Ascend"] = settings.AscendKey,
            ["Descend"] = settings.DescendKey,
            ["Lock"] = settings.LockKey
        };

        foreach (var pair in bindings)
        {
            if (!SupportedKeys.Contains(pair.Value))
            {
                error = $"{pair.Key} key '{pair.Value}' is not supported.";
                return false;
            }

            if (pair.Value is "LeftShift" or "RightShift")
            {
                error = "Shift keys are reserved for Roblox Shift Lock and cannot be assigned to SkyExecutorRbx controls.";
                return false;
            }
        }

        var duplicate = bindings
            .GroupBy(pair => pair.Value, StringComparer.OrdinalIgnoreCase)
            .FirstOrDefault(group => group.Count() > 1);

        if (duplicate is not null)
        {
            error = $"The {duplicate.Key} key is assigned more than once.";
            return false;
        }

        if (!string.IsNullOrWhiteSpace(settings.CameraTargetName))
        {
            var target = settings.CameraTargetName.Trim();
            if (target.Length is < 3 or > 20 ||
                target.Any(ch => !((ch >= 'A' && ch <= 'Z') ||
                                   (ch >= 'a' && ch <= 'z') ||
                                   (ch >= '0' && ch <= '9') ||
                                   ch == '_')))
            {
                error = "Camera target must be a Roblox username (3–20 letters, numbers, or underscores).";
                return false;
            }
        }

        if (!string.IsNullOrWhiteSpace(settings.RobloxUserId) &&
            (!long.TryParse(settings.RobloxUserId, out var userId) || userId <= 0))
        {
            error = "Roblox User ID must be a positive number, or left empty for Studio-only testing.";
            return false;
        }

        error = string.Empty;
        return true;
    }

    public static IReadOnlyDictionary<string, string> GetBindings(AppSettings settings) =>
        new Dictionary<string, string>(StringComparer.Ordinal)
        {
            ["ToggleKey"] = settings.ToggleKey,
            ["ForwardKey"] = settings.ForwardKey,
            ["BackwardKey"] = settings.BackwardKey,
            ["LeftKey"] = settings.LeftKey,
            ["RightKey"] = settings.RightKey,
            ["AscendKey"] = settings.AscendKey,
            ["DescendKey"] = settings.DescendKey,
            ["LockKey"] = settings.LockKey
        };

    private static HashSet<string> BuildSupportedKeys()
    {
        var keys = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
        {
            "Space", "LeftControl", "RightControl", "LeftShift", "RightShift",
            "Tab", "Return", "Escape", "Backspace", "CapsLock"
        };

        for (char c = 'A'; c <= 'Z'; c++)
            keys.Add(c.ToString());

        string[] digits = ["Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"];
        foreach (var digit in digits)
            keys.Add(digit);

        return keys;
    }
}