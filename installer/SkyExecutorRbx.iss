#define AppName "SkyExecutorRbx"
#define AppVersion "0.1.0"
#define AppPublisher "Sky Pixel"
#ifndef AppSource
  #define AppSource "..\artifacts\publish"
#endif

[Setup]
AppId={{7A4E8C33-E3E8-4F17-AD04-4A2D84B7DDA1}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={localappdata}\Programs\SkyExecutorRbx
DefaultGroupName={#AppName}
OutputDir=..\artifacts\installer
OutputBaseFilename=SkyExecutorRbx-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=lowest
UninstallDisplayIcon={app}\SkyExecutorRbx.exe
DisableProgramGroupPage=yes

[Files]
Source: "{#AppSource}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\SkyExecutorRbx"; Filename: "{app}\SkyExecutorRbx.exe"
Name: "{autodesktop}\SkyExecutorRbx"; Filename: "{app}\SkyExecutorRbx.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"

[Run]
Filename: "{app}\SkyExecutorRbx.exe"; Description: "Launch SkyExecutorRbx"; Flags: nowait postinstall skipifsilent