; 使用 Inno Setup 7 编译。安装程序、卸载程序和游戏全部使用原生 x64。
#ifndef GameFile
  #error "请通过 build-windows.ps1 指定游戏文件"
#endif
#ifndef GameVersion
  #error "缺少游戏版本号"
#endif
#define GameName "生活费是真的不够花"
#define PackageName GameName + " (x64)"
#define Repo "https://github.com/chencyyy24/game_monly"

[Setup]
AppId=game_monly-x64
AppName={#PackageName}
AppVersion={#GameVersion}
AppVerName={#GameName} v{#GameVersion} (x64)
AppPublisher=game_monly
AppPublisherURL={#Repo}
AppUpdatesURL={#Repo}/releases
VersionInfoDescription={#GameName} 安装程序 (x64)
VersionInfoVersion={#GameVersion}.0
VersionInfoProductName={#GameName}
VersionInfoProductVersion={#GameVersion}.0
VersionInfoOriginalFileName=game_monly-win-x64-setup.exe
SetupArchitecture=x64
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
; 独立的注册项和程序目录，保留旧安装，两个版本共用原有用户存档。
DefaultDirName={localappdata}\Programs\game_monly-x64
DefaultGroupName={#PackageName}
DisableProgramGroupPage=yes
DisableDirPage=no
DisableWelcomePage=no
WizardStyle=modern
OutputBaseFilename=game_monly-win-x64-setup
UninstallDisplayIcon={app}\game_monly.exe
UninstallDisplayName={#PackageName}
Compression=lzma2/normal
SolidCompression=yes
CloseApplications=no
RestartApplications=no
ShowLanguageDialog=no

[Languages]
Name: "zh_CN"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"

[Messages]
WelcomeLabel1=准备安装《{#GameName}》
WelcomeLabel2=欢迎来到梧桐湾大学！手里的这笔生活费，能撑过接下来的 28 天吗？%n%n向导将为当前用户安装 Windows 64 位月度试玩版，并在开始菜单中创建快捷方式。无需安装 Godot，安装后可以离线游玩。%n%n如要更新，请先关闭游戏。已有存档会保留。
FinishedLabel=《{#GameName}》64 位版已安装。%n%n可以从开始菜单打开游戏。进度自动保存在当前 Windows 用户的存档目录中，卸载时会保留。
ConfirmUninstall=确认卸载《{#GameName}》64 位版吗？%n%n存档、历史账单和设置将保留。

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; GroupDescription: "快捷方式"; Flags: unchecked

[Files]
Source: "{#GameFile}"; DestDir: "{app}"; DestName: "game_monly.exe"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\{#PackageName}"; Filename: "{app}\game_monly.exe"; WorkingDir: "{app}"
Name: "{userdesktop}\{#PackageName}"; Filename: "{app}\game_monly.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\game_monly.exe"; WorkingDir: "{app}"; Description: "启动《{#GameName}》"; Flags: postinstall nowait skipifsilent
