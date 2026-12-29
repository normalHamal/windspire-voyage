Unicode True
RequestExecutionLevel user
ManifestDPIAware True
SetCompressor /FINAL lzma
SetCompressorDictSize 32
SetDatablockOptimize on
CRCCheck force
ShowInstDetails nevershow
ShowUninstDetails nevershow
!include "MUI2.nsh"
!include "x64.nsh"
!include "LogicLib.nsh"

!define APP "风栖遗境 · 巡剑篇"
!define VERSION "3.0.0"
!define MENU "$SMPROGRAMS\Windspire Voyage"
!define ENTRY "Software\Microsoft\Windows\CurrentVersion\Uninstall\WindspireVoyage"
!define DESKTOP_LINK "$DESKTOP\${APP}.lnk"

Name "${APP}"
OutFile "${OUTFILE}"
Caption "${APP}　|　安装"
UninstallCaption "${APP}　|　卸载"
BrandingText "Windspire Voyage   /   ${VERSION}   ·   x64"
InstallDir "$LOCALAPPDATA\Programs\Windspire Voyage"
VIProductVersion "3.0.0.0"
VIAddVersionKey /LANG=2052 "ProductName" "${APP}"
VIAddVersionKey /LANG=2052 "FileDescription" "Windspire Voyage · 安装程序"
VIAddVersionKey /LANG=2052 "CompanyName" "Windspire"
VIAddVersionKey /LANG=2052 "LegalCopyright" "Windspire"
VIAddVersionKey /LANG=2052 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=2052 "ProductVersion" "${VERSION}"
VIAddVersionKey /LANG=2052 "OriginalFilename" "${OUTFILE}"

!define MUI_ICON "game.ico"
!define MUI_UNICON "game.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "cover.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "cover.bmp"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "${APP}"
!define MUI_WELCOMEPAGE_TEXT "七封信，寄自一座消失了四百年的城。$\r$\n$\r$\n跟随巡剑人岑渡，穿过钟堡，走访七地。你可以独自启程，也可以接入手柄，在同一台电脑上分屏游玩。$\r$\n$\r$\n本版支持 Windows 64 位，安装后可离线游玩。"
!insertmacro MUI_PAGE_WELCOME
!define MUI_DIRECTORYPAGE_TEXT_TOP "选择游戏的安装位置。建议使用默认目录或一个空文件夹。存档和造境蓝图单独保存在当前用户的应用数据目录。"
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE VerifyDirectory
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "准备启程"
!define MUI_FINISHPAGE_TEXT "游戏已安装。选择「启程巡剑」开始冒险，选择「风物鉴赏」近看岑渡。$\r$\n$\r$\n游戏中按 F1 查看操作，按 F5 保存旅程。开始菜单的 Windspire Voyage 文件夹中也有操作指南。"
!define MUI_FINISHPAGE_RUN "$INSTDIR\Voyage.exe"
!define MUI_FINISHPAGE_RUN_TEXT "启动游戏"
!define MUI_FINISHPAGE_SHOWREADME
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopShortcut
!define MUI_FINISHPAGE_SHOWREADME_TEXT "创建桌面快捷方式"
!define MUI_FINISHPAGE_NOREBOOTSUPPORT
!insertmacro MUI_PAGE_FINISH

!define MUI_UNCONFIRMPAGE_TEXT_TOP "将卸载《${APP}》并移除快捷方式。你的旅程存档、操作设置和造境蓝图会保留。"
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!define MUI_FINISHPAGE_TITLE "游戏已卸载"
!define MUI_FINISHPAGE_TEXT "存档、设置和蓝图已保留。下次安装后，可从「继续旅程」回到上次的存档。"
!define MUI_FINISHPAGE_NOREBOOTSUPPORT
!insertmacro MUI_UNPAGE_FINISH
!insertmacro MUI_LANGUAGE "SimpChinese"

Var Previous
Var Finding
Var Candidate

Function .onInit
    SetShellVarContext current
    ${IfNot} ${RunningX64}
        MessageBox MB_ICONSTOP|MB_OK "此游戏需要 64 位 Windows。" /SD IDOK
        SetErrorLevel 2
        Abort
    ${EndIf}
    SetRegView 64
    ReadRegStr $Previous HKCU "${ENTRY}" "InstallLocation"
    StrCmp $Previous "" +2
    StrCpy $INSTDIR $Previous
FunctionEnd

; Only install to an empty directory or a directory that was registered by this installer.
Function VerifyDirectory
    StrCmp $Previous "" fresh
    StrCmp $Previous $INSTDIR 0 moved
    IfFileExists "$INSTDIR\Uninstall.exe" good fresh
moved:
    MessageBox MB_OK|MB_ICONEXCLAMATION "已安装在 $Previous。若要换位置，请先卸载原版。旅程存档会保留。" /SD IDOK
    SetErrorLevel 3
    Abort
fresh:
    FindFirst $Finding $Candidate "$INSTDIR\*"
next:
    StrCmp $Candidate "" empty
    StrCmp $Candidate "." skip
    StrCmp $Candidate ".." skip
    FindClose $Finding
    MessageBox MB_ICONEXCLAMATION|MB_OK "这个文件夹中已有其他文件。请另选一个空文件夹，原有文件将保持不变。" /SD IDOK
    SetErrorLevel 4
    Abort
skip:
    FindNext $Finding $Candidate
    Goto next
empty:
    FindClose $Finding
good:
    SetErrorLevel 0
FunctionEnd

Function DesktopShortcut
    SetOutPath "$INSTDIR"
    CreateShortcut "${DESKTOP_LINK}" "$INSTDIR\Voyage.exe" "" "$INSTDIR\Voyage.exe" 0 SW_SHOWNORMAL "" "启程巡剑"
    IfErrors +2
    WriteRegDWORD HKCU "${ENTRY}" "HasDesktopShortcut" 1
FunctionEnd

Section "Windspire Voyage" SecMain
    SectionIn RO
    Call VerifyDirectory
    SetOutPath "$INSTDIR"
    SetOverwrite on
    ; Keep the old executable intact until the new one has been extracted successfully.
    DetailPrint "正在安装游戏和七地场景…"
    Delete "$INSTDIR\Voyage.installing"
    ClearErrors
!ifdef TEST_WIZARD
    File "/oname=Voyage.installing" "game.ico"
!else
    File "/oname=Voyage.installing" "payload\Voyage.exe"
!endif
    IfErrors failed
replace:
    System::Call 'kernel32::MoveFileExW(w "$INSTDIR\Voyage.installing", w "$INSTDIR\Voyage.exe", i 9) i.r0'
    StrCmp $0 0 0 installed
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "未能写入游戏。请关闭运行中的《巡剑篇》，确认安装目录可写，再点「重试」。" /SD IDCANCEL IDRETRY replace
failed:
    Delete "$INSTDIR\Voyage.installing"
    SetErrorLevel 5
    Abort "未能安装游戏。"
installed:
    ClearErrors
    File "payload\巡剑篇说明.txt"
    File "payload\巡剑与造境.md"
    File "payload\Credits.txt"
    File "payload\NOTICE.txt"
    File "payload\OFL.txt"
    File "payload\Guiting-OFL.txt"
    WriteUninstaller "$INSTDIR\Uninstall.exe"
    IfErrors setup_error
    WriteRegStr HKCU "${ENTRY}" "DisplayName" "${APP}"
    WriteRegStr HKCU "${ENTRY}" "DisplayVersion" "${VERSION}"
    WriteRegStr HKCU "${ENTRY}" "Publisher" "Windspire"
    WriteRegStr HKCU "${ENTRY}" "InstallLocation" "$INSTDIR"
    WriteRegStr HKCU "${ENTRY}" "DisplayIcon" "$INSTDIR\Voyage.exe,0"
    WriteRegStr HKCU "${ENTRY}" "UninstallString" '$\"$INSTDIR\Uninstall.exe$\"'
    WriteRegStr HKCU "${ENTRY}" "QuietUninstallString" '$\"$INSTDIR\Uninstall.exe$\" /S'
    WriteRegDWORD HKCU "${ENTRY}" "NoModify" 1
    WriteRegDWORD HKCU "${ENTRY}" "NoRepair" 1
    WriteRegDWORD HKCU "${ENTRY}" "EstimatedSize" ${ESTIMATE_KB}
    IfErrors setup_error
    CreateDirectory "${MENU}"
    CreateShortcut "${MENU}\${APP}.lnk" "$INSTDIR\Voyage.exe" "" "$INSTDIR\Voyage.exe" 0 SW_SHOWNORMAL "" "启程巡剑"
    CreateShortcut "${MENU}\看岑渡.lnk" "$INSTDIR\Voyage.exe" "-- --cen-du" "$INSTDIR\Voyage.exe" 0 SW_SHOWNORMAL "" "进入风物鉴赏"
    CreateShortcut "${MENU}\操作指南.lnk" "$INSTDIR\巡剑篇说明.txt"
    IfSilent 0 done
    Call DesktopShortcut
    Goto done
setup_error:
    SetErrorLevel 6
    Abort "无法写入安装信息。请检查剩余空间和目录权限。"
done:
    SetErrorLevel 0
SectionEnd

Function un.onInit
    SetShellVarContext current
    SetRegView 64
    ReadRegStr $Previous HKCU "${ENTRY}" "InstallLocation"
    StrCmp $Previous $INSTDIR ok
    MessageBox MB_ICONEXCLAMATION|MB_OK "请使用 Windows 已安装的应用列表卸载此游戏。" /SD IDOK
    SetErrorLevel 7
    Abort
ok:
FunctionEnd

Section "Uninstall"
close_game:
    ClearErrors
    Delete "$INSTDIR\Voyage.exe"
    IfErrors 0 other
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "请关闭《巡剑篇》，再点「重试」。" /SD IDCANCEL IDRETRY close_game
    SetErrorLevel 8
    Abort
other:
    ReadRegDWORD $0 HKCU "${ENTRY}" "HasDesktopShortcut"
    StrCmp $0 1 0 +2
    Delete "${DESKTOP_LINK}"
    Delete "${MENU}\${APP}.lnk"
    Delete "${MENU}\看岑渡.lnk"
    Delete "${MENU}\操作指南.lnk"
    RMDir "${MENU}"
    Delete "$INSTDIR\巡剑篇说明.txt"
    Delete "$INSTDIR\巡剑与造境.md"
    Delete "$INSTDIR\Credits.txt"
    Delete "$INSTDIR\NOTICE.txt"
    Delete "$INSTDIR\OFL.txt"
    Delete "$INSTDIR\Guiting-OFL.txt"
    Delete "$INSTDIR\Uninstall.exe"
    DeleteRegKey HKCU "${ENTRY}"
    RMDir "$INSTDIR"
    SetErrorLevel 0
SectionEnd
