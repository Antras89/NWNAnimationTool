#ifndef AppVersion
  #define AppVersion "2026.12.03"
#endif
#ifndef PayloadDir
  #error PayloadDir is required
#endif
#ifndef OutputDir
  #define OutputDir "..\dist"
#endif
[Setup]
AppId={{149A4600-2132-46E3-8B50-C03E234BF7B5}
AppName=NWN Animation Tool
AppVersion={#AppVersion}
AppPublisher=NWNAnimationTool contributors
AppPublisherURL=https://github.com/SaverioTrapasso/NWNAnimationTool
DefaultDirName={localappdata}\Programs\NWNAnimationTool
DefaultGroupName=NWN Animation Tool
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=NWNAnimationTool-Setup-{#AppVersion}-win64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
LicenseFile=..\LICENSE
UninstallDisplayIcon={app}\NWNAnimationTool.exe
CloseApplications=yes
RestartApplications=no
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "polish"; MessagesFile: "compiler:Languages\Polish.isl"
[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked
[Files]
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Excludes: "*.pyc,*.import,__pycache__\*"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{group}\NWN Animation Tool"; Filename: "{app}\NWNAnimationTool.exe"; Parameters: "--main-pack ""{app}\NWNAnimationTool.pck"""; WorkingDir: "{app}"
Name: "{autodesktop}\NWN Animation Tool"; Filename: "{app}\NWNAnimationTool.exe"; Parameters: "--main-pack ""{app}\NWNAnimationTool.pck"""; WorkingDir: "{app}"; Tasks: desktopicon
[Run]
Filename: "{app}\NWNAnimationTool.exe"; Parameters: "--main-pack ""{app}\NWNAnimationTool.pck"""; Description: "Launch NWN Animation Tool"; Flags: nowait postinstall skipifsilent
