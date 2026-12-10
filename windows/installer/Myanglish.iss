#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef RepoRoot
  #define RepoRoot "..\.."
#endif
#define BuildRoot RepoRoot + "\build"

[Setup]
AppId={{981AADD3-D744-4F6D-8797-46A7C4E689DE}
AppName=Myanglish
AppVersion={#AppVersion}
AppPublisher=Myanglish
AppPublisherURL=https://xuf313.github.io/myanglish-keyboard/
DefaultDirName={autopf}\Myanglish
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputDir={#BuildRoot}\installer
OutputBaseFilename=Myanglish-Setup
Compression=lzma2
SolidCompression=yes
LicenseFile={#RepoRoot}\LICENSE
UninstallDisplayName=Myanglish
CloseApplications=no
SetupLogging=yes

[Files]
Source: "{#BuildRoot}\x64\Release\MyanglishEngine.exe"; DestDir: "{app}"; Flags: ignoreversion restartreplace uninsrestartdelete
Source: "{#RepoRoot}\dist\myanglish-windows.js"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RepoRoot}\dist\data.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#BuildRoot}\x64\Release\MyanglishTip.dll"; DestDir: "{app}\x64"; Flags: ignoreversion restartreplace uninsrestartdelete regserver 64bit
Source: "{#BuildRoot}\x86\Release\MyanglishTip.dll"; DestDir: "{app}\x86"; Flags: ignoreversion restartreplace uninsrestartdelete regserver 32bit
Source: "{#RepoRoot}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RepoRoot}\data\SOURCES.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#RepoRoot}\windows\installer\language.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\language.ps1"" -Add"; Flags: runhidden runasoriginaluser waituntilterminated; StatusMsg: "Adding the Myanglish keyboard..."

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/f /im MyanglishEngine.exe"; Flags: runhidden waituntilterminated; RunOnceId: "StopEngine"
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\language.ps1"" -Remove"; Flags: runhidden waituntilterminated; RunOnceId: "RemoveKeyboard"
