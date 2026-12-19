Unicode true
RequestExecutionLevel user
ManifestDPIAware true
SetCompressor /SOLID lzma
SetCompressorDictSize 16
SetDatablockOptimize on
CRCCheck force
ShowInstDetails nevershow
ShowUninstDetails nevershow

!include "MUI2.nsh"
!include "LogicLib.nsh"

!define GAME "生活费是真的不够花"
!define GAME_FILE "game_monly.exe"
!define REMOVE_FILE "uninstall_game_monly.exe"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\game_monly"
!define SITE "https://github.com/chencyyy24/game_monly"

Name "${GAME}"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\Programs\game_monly"
InstallDirRegKey HKCU "${UNINSTALL_KEY}" "InstallLocation"
BrandingText "game_monly  ·  v${VERSION}  ·  Windows x86"
VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=2052 "ProductName" "${GAME}"
VIAddVersionKey /LANG=2052 "FileDescription" "${GAME} 安装程序 (x86)"
VIAddVersionKey /LANG=2052 "FileVersion" "${VERSION}.0"
VIAddVersionKey /LANG=2052 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=2052 "LegalCopyright" ""
VIAddVersionKey /LANG=2052 "OriginalFilename" "game_monly-win-x86-setup.exe"

!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "准备安装《${GAME}》"
!define MUI_WELCOMEPAGE_TEXT "欢迎来到梧桐湾大学。手里的这笔生活费，能不能撑过接下来的 28 天？$\r$\n$\r$\n本程序将为当前用户安装月度试玩版，并在开始菜单中创建游戏快捷方式。安装和游玩均无需联网。$\r$\n$\r$\n如需更新，请先关闭正在运行的游戏。"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\${GAME_FILE}"
!define MUI_FINISHPAGE_RUN_TEXT "启动《${GAME}》"
!define MUI_FINISHPAGE_TEXT "安装完成。可以随时从开始菜单找到游戏。$\r$\n$\r$\n进度会自动保存到当前 Windows 用户的本机存档目录。"
!insertmacro MUI_PAGE_FINISH
!define MUI_UNCONFIRMPAGE_TEXT_TOP "即将卸载《${GAME}》。本机存档、历史账单和设置将保留。"
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"

Section "月度试玩版" SEC_MAIN
    SetShellVarContext current
    SetOutPath "$INSTDIR"
    SetOverwrite on
    ClearErrors
    File /oname=${GAME_FILE} "${BINARY}"
    IfErrors install_error
    WriteUninstaller "$INSTDIR\${REMOVE_FILE}"
    IfErrors install_error

    ; 只登记当前用户的开始菜单和卸载入口。重装时沿用原路径。
    CreateDirectory "$SMPROGRAMS\${GAME}"
    CreateShortCut "$SMPROGRAMS\${GAME}\${GAME}.lnk" "$INSTDIR\${GAME_FILE}" "" "$INSTDIR\${GAME_FILE}" 0
    WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "${GAME} (x86)"
    WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "${UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayIcon" '"$INSTDIR\${GAME_FILE}",0'
    WriteRegStr HKCU "${UNINSTALL_KEY}" "URLInfoAbout" "${SITE}"
    WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\${REMOVE_FILE}"'
    WriteRegStr HKCU "${UNINSTALL_KEY}" "QuietUninstallString" '"$INSTDIR\${REMOVE_FILE}" /S'
    WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoModify" 1
    WriteRegDWORD HKCU "${UNINSTALL_KEY}" "NoRepair" 1
    WriteRegDWORD HKCU "${UNINSTALL_KEY}" "EstimatedSize" ${SIZE_KB}
    IfErrors install_error
    Goto installed
    install_error:
        SetErrorLevel 1
        Abort "安装未完成。请关闭游戏并检查目录权限和磁盘空间。"
    installed:
SectionEnd

Section "Uninstall"
    ; 不递归清空安装目录，不触碰用户存档或反馈文件。
    SetShellVarContext current
    ClearErrors
    Delete "$INSTDIR\${GAME_FILE}"
    ${If} ${Errors}
        SetErrorLevel 1
        Abort "暂时无法删除游戏文件。请关闭游戏后再试。"
    ${EndIf}
    ReadRegStr $0 HKCU "${UNINSTALL_KEY}" "InstallLocation"
    ${If} $0 == "$INSTDIR"
        Delete "$SMPROGRAMS\${GAME}\${GAME}.lnk"
        RMDir "$SMPROGRAMS\${GAME}"
        DeleteRegKey HKCU "${UNINSTALL_KEY}"
    ${EndIf}
    Delete "$INSTDIR\${REMOVE_FILE}"
    RMDir "$INSTDIR"
SectionEnd
