#ifndef PayloadDir
  #error PayloadDir is required
#endif
#ifndef InstallerOutputDir
  #error InstallerOutputDir is required
#endif
#ifndef MyAppVersion
  #define MyAppVersion "6.7.8"
#endif

[Setup]
AppId={{129CA4D4-938B-49C5-9B5A-830E139E4E42}
AppName=AstraGram
AppVersion={#MyAppVersion}
AppPublisher=AstraGram
DefaultDirName={%USERPROFILE}\AstraGram
DefaultGroupName=AstraGram
DisableDirPage=no
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
MinVersion=10.0
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#InstallerOutputDir}
OutputBaseFilename=AstraGram-Setup-x64
SetupIconFile=..\Resources\art\icon256.ico
UninstallDisplayName=AstraGram
UninstallDisplayIcon={app}\AstraGram.exe
Compression=lzma2/normal
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
SetupLogging=yes

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Dirs]
Name: "{app}\TelegramForcePortable"

[Files]
Source: "{#PayloadDir}\AstraGram.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#PayloadDir}\TelegramForcePortable\README.txt"; DestDir: "{app}\TelegramForcePortable"; Flags: ignoreversion

[Icons]
Name: "{userdesktop}\AstraGram"; Filename: "{app}\AstraGram.exe"; WorkingDir: "{app}"
Name: "{userprograms}\AstraGram"; Filename: "{app}\AstraGram.exe"; WorkingDir: "{app}"

[Run]
Filename: "{app}\AstraGram.exe"; Description: "{cm:LaunchProgram,AstraGram}"; Flags: nowait postinstall skipifsilent
