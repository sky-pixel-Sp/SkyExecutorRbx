using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using SkyExecutorRbx.Services;

namespace SkyExecutorRbx;

public partial class MainWindow : Window
{
    private readonly AppSettings _settings;
    private string? _capturingBinding;
    private bool _isInitializing = true;

    public MainWindow()
    {
        _settings = SettingsStore.Load();
        InitializeComponent();
        _isInitializing = false;

        SpeedSlider.Value = Math.Clamp(_settings.FlightSpeed, 10, 160);
        RobloxUserIdBox.Text = _settings.RobloxUserId;
        CameraTargetNameBox.Text = _settings.CameraTargetName;
        RefreshControls();
        ShowPage("overview");
    }

    private void RefreshControls()
    {
        SpeedValueText.Text = _settings.FlightSpeed.ToString();
        OverviewSpeedText.Text = _settings.FlightSpeed.ToString();
        OverviewToggleKey.Text = _settings.ToggleKey;
        OverviewLockKey.Text = _settings.LockKey;

        ToggleKeyButton.Content = _settings.ToggleKey;
        ForwardKeyButton.Content = _settings.ForwardKey;
        BackwardKeyButton.Content = _settings.BackwardKey;
        LeftKeyButton.Content = _settings.LeftKey;
        RightKeyButton.Content = _settings.RightKey;
        AscendKeyButton.Content = _settings.AscendKey;
        DescendKeyButton.Content = _settings.DescendKey;
        LockKeyButton.Content = _settings.LockKey;
    }

    private void ShowPage(string page)
    {
        OverviewPage.Visibility = page == "overview" ? Visibility.Visible : Visibility.Collapsed;
        FlightPage.Visibility = page == "flight" ? Visibility.Visible : Visibility.Collapsed;
        KeybindsPage.Visibility = page == "keybinds" ? Visibility.Visible : Visibility.Collapsed;
        SetupPage.Visibility = page == "setup" ? Visibility.Visible : Visibility.Collapsed;

        (PageEyebrow.Text, PageTitle.Text, PageDescription.Text) = page switch
        {
            "flight" => ("MOVEMENT CONFIGURATION", "Flight Lab", "Tune movement speed and camera-follow behaviour for your integrated Studio package."),
            "keybinds" => ("INPUT CONFIGURATION", "Keybinds", "Choose the exact keyboard controls used by the Roblox Flight Lab package."),
            "setup" => ("EXPERIENCE INTEGRATION", "Studio Setup", "Export the client and server scripts for a Roblox experience you own or are authorized to modify."),
            _ => ("CONTROL CENTER", "Overview", "Configure a reusable flight package for your own Roblox experiences.")
        };
    }

    private void NavOverview_Click(object sender, RoutedEventArgs e) => ShowPage("overview");
    private void NavFlight_Click(object sender, RoutedEventArgs e) => ShowPage("flight");
    private void NavKeybinds_Click(object sender, RoutedEventArgs e) => ShowPage("keybinds");
    private void NavSetup_Click(object sender, RoutedEventArgs e) => ShowPage("setup");

    private void SpeedSlider_ValueChanged(object sender, RoutedPropertyChangedEventArgs<double> e)
    {
        if (_isInitializing || SpeedValueText is null)
            return;

        _settings.FlightSpeed = (int)Math.Round(e.NewValue);
        SpeedValueText.Text = _settings.FlightSpeed.ToString();
        OverviewSpeedText.Text = _settings.FlightSpeed.ToString();
        SaveSettings();
    }

    private void BindKey_Click(object sender, RoutedEventArgs e)
    {
        if (sender is not Button button || button.Tag is not string bindingName)
            return;

        _capturingBinding = bindingName;
        button.Content = "PRESS A KEY";
        CaptureHintText.Text = "Waiting for a key press · Esc cancels";
        Keyboard.Focus(this);
        StatusText.Text = $"Listening for {bindingName.Replace("Key", string.Empty)} key…";
    }

    private void Window_PreviewKeyDown(object sender, KeyEventArgs e)
    {
        if (_capturingBinding is null)
            return;

        e.Handled = true;
        var key = e.Key == Key.System ? e.SystemKey : e.Key;

        if (key == Key.Escape)
        {
            CancelKeyCapture();
            return;
        }

        var robloxKey = ToRobloxKey(key);
        if (robloxKey is null)
        {
            CaptureHintText.Text = "That key is not supported. Use letters, Space, Ctrl, Shift, Tab, Enter, or 0–9.";
            return;
        }

        var previous = GetBindingValue(_capturingBinding);
        SetBindingValue(_capturingBinding, robloxKey);

        if (!SettingsValidator.Validate(_settings, out var error))
        {
            SetBindingValue(_capturingBinding, previous);
            CaptureHintText.Text = error;
            StatusText.Text = "Key not assigned · resolve the duplicate binding";
            return;
        }

        var changed = _capturingBinding;
        _capturingBinding = null;
        RefreshControls();
        CaptureHintText.Text = $"{changed!.Replace("Key", string.Empty)} assigned to {robloxKey}. Settings saved automatically.";
        SaveSettings();
    }

    private void CancelKeyCapture()
    {
        _capturingBinding = null;
        RefreshControls();
        CaptureHintText.Text = "Key capture cancelled. Your previous bindings are unchanged.";
        StatusText.Text = "Ready · Settings saved locally";
    }

    private static string? ToRobloxKey(Key key)
    {
        if ((int)key >= (int)Key.A && (int)key <= (int)Key.Z)
            return key.ToString();

        if ((int)key >= (int)Key.D0 && (int)key <= (int)Key.D9)
        {
            string[] names = ["Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"];
            return names[(int)key - (int)Key.D0];
        }

        return key switch
        {
            Key.Space => "Space",
            Key.LeftCtrl => "LeftControl",
            Key.RightCtrl => "RightControl",
            Key.LeftShift => "LeftShift",
            Key.RightShift => "RightShift",
            Key.Tab => "Tab",
            Key.Return => "Return",
            Key.Escape => "Escape",
            Key.Back => "Backspace",
            Key.CapsLock => "CapsLock",
            _ => null
        };
    }

    private string GetBindingValue(string propertyName) => propertyName switch
    {
        "ToggleKey" => _settings.ToggleKey,
        "ForwardKey" => _settings.ForwardKey,
        "BackwardKey" => _settings.BackwardKey,
        "LeftKey" => _settings.LeftKey,
        "RightKey" => _settings.RightKey,
        "AscendKey" => _settings.AscendKey,
        "DescendKey" => _settings.DescendKey,
        "LockKey" => _settings.LockKey,
        _ => throw new ArgumentOutOfRangeException(nameof(propertyName))
    };

    private void SetBindingValue(string propertyName, string value)
    {
        switch (propertyName)
        {
            case "ToggleKey": _settings.ToggleKey = value; break;
            case "ForwardKey": _settings.ForwardKey = value; break;
            case "BackwardKey": _settings.BackwardKey = value; break;
            case "LeftKey": _settings.LeftKey = value; break;
            case "RightKey": _settings.RightKey = value; break;
            case "AscendKey": _settings.AscendKey = value; break;
            case "DescendKey": _settings.DescendKey = value; break;
            case "LockKey": _settings.LockKey = value; break;
            default: throw new ArgumentOutOfRangeException(nameof(propertyName));
        }
    }

    private void CameraTargetNameBox_TextChanged(object sender, TextChangedEventArgs e)
    {
        if (_isInitializing || CameraTargetNameBox is null)
            return;

        _settings.CameraTargetName = CameraTargetNameBox.Text.Trim();
        if (SettingsValidator.Validate(_settings, out var error))
            SaveSettings();
        else
            StatusText.Text = error;
    }

    private void RobloxUserIdBox_TextChanged(object sender, TextChangedEventArgs e)
    {
        if (_isInitializing || RobloxUserIdBox is null)
            return;

        _settings.RobloxUserId = RobloxUserIdBox.Text.Trim();
        SaveSettings();
    }

    private void Export_Click(object sender, RoutedEventArgs e)
    {
        try
        {
            var path = PackageExporter.Export(_settings);
            ExportPathText.Text = path;
            StatusText.Text = "Package exported successfully";
            MessageBox.Show(
                $"Roblox Flight Lab package exported successfully.\n\n{path}\n\nInstall the server Script and client LocalScript in your own Studio experience.",
                "SkyExecutorRbx · Export complete",
                MessageBoxButton.OK,
                MessageBoxImage.Information);
        }
        catch (Exception ex)
        {
            StatusText.Text = "Export failed · check configuration";
            MessageBox.Show(ex.Message, "SkyExecutorRbx · Export failed", MessageBoxButton.OK, MessageBoxImage.Warning);
        }
    }

    private void SaveSettings()
    {
        try
        {
            SettingsStore.Save(_settings);
            StatusText.Text = "Ready · Settings saved locally";
        }
        catch (Exception ex)
        {
            StatusText.Text = $"Unable to save settings: {ex.Message}";
        }
    }

    private void TitleBar_MouseLeftButtonDown(object sender, MouseButtonEventArgs e)
    {
        if (IsWithinButton(e.OriginalSource as DependencyObject))
            return;

        if (e.ClickCount == 2)
        {
            WindowState = WindowState == WindowState.Maximized ? WindowState.Normal : WindowState.Maximized;
            return;
        }

        if (e.ButtonState == MouseButtonState.Pressed)
            DragMove();
    }

    private static bool IsWithinButton(DependencyObject? source)
    {
        while (source is not null)
        {
            if (source is Button)
                return true;
            source = VisualTreeHelper.GetParent(source);
        }
        return false;
    }

    private void WindowMin_Click(object sender, RoutedEventArgs e) => this.WindowState = System.Windows.WindowState.Minimized;

    private void WindowMax_Click(object sender, RoutedEventArgs e) =>
        this.WindowState = this.WindowState == System.Windows.WindowState.Maximized
            ? System.Windows.WindowState.Normal
            : System.Windows.WindowState.Maximized;

    private void WindowClose_Click(object sender, RoutedEventArgs e) => Close();
}