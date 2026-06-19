Unicode true
ManifestDPIAware true
RequestExecutionLevel admin

!include "MUI2.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!include "WinVer.nsh"
!include "FileFunc.nsh"

!define PRODUCT_NAME "FxSound"
!define PRODUCT_VERSION "1.2.10.0"
!define PRODUCT_PUBLISHER "FxSound LLC"
!define PRODUCT_WEB_SITE "https://www.fxsound.com"
!define PRODUCT_UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\FxSound"
!define PRODUCT_REG_KEY "Software\FxSound LLC\FxSound"
!define ROOT_DIR "${__FILEDIR__}\..\.."
!define APP_EXE "${ROOT_DIR}\bin\x64\FxSound.exe"
!define FXDIAG_EXE "${ROOT_DIR}\bin\x64\fxdiag.exe"
!define RESOURCES_DIR "${ROOT_DIR}\Installer\Resources"
!define APPS_DIR "${ROOT_DIR}\Installer\Apps\Version14"
!define DRIVERS_DIR "${ROOT_DIR}\Installer\Drivers\Version14"

Name "${PRODUCT_NAME}"
OutFile "Output\fxsound_setup_${PRODUCT_VERSION}_x64.exe"
InstallDir "$PROGRAMFILES64\FxSound LLC\FxSound"
InstallDirRegKey HKLM "${PRODUCT_REG_KEY}" "Path"
Icon "${RESOURCES_DIR}\fxsound.ico"
UninstallIcon "${RESOURCES_DIR}\fxsound.ico"

VIProductVersion "${PRODUCT_VERSION}"
VIAddVersionKey "ProductName" "${PRODUCT_NAME}"
VIAddVersionKey "CompanyName" "${PRODUCT_PUBLISHER}"
VIAddVersionKey "FileDescription" "${PRODUCT_NAME} Setup"
VIAddVersionKey "FileVersion" "${PRODUCT_VERSION}"
VIAddVersionKey "ProductVersion" "${PRODUCT_VERSION}"
VIAddVersionKey "LegalCopyright" "FxSound LLC"

!define MUI_ABORTWARNING
!define MUI_ICON "${RESOURCES_DIR}\fxsound.ico"
!define MUI_UNICON "${RESOURCES_DIR}\fxsound.ico"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "English"

Var DriverDir
Var DriverTool
Var DriverInf
Var ExecCode
Var ExecOutput
Var ShortcutPath
Var LogFile
Var LogHandle
Var LogLine

Function .onInit
  SetRegView 64
  SetShellVarContext all
  Call InitLog
  Push "FxSound installer started. Version=${PRODUCT_VERSION}"
  Call WriteLog
  Push "Command line: $CMDLINE"
  Call WriteLog

  ${IfNot} ${RunningX64}
    Push "Unsupported platform: installer requires 64-bit Windows."
    Call WriteLog
    MessageBox MB_ICONSTOP "${PRODUCT_NAME} NSIS package currently supports 64-bit Windows only."
    Abort
  ${EndIf}
FunctionEnd

Function InitLog
  ${GetParameters} $0
  ${GetOptions} $0 "/LOGPATH=" $LogFile
  ${If} ${Errors}
    ClearErrors
    StrCpy $LogFile "$APPDATA\FxSound\Logs\FxSound_NSIS_install.log"
  ${EndIf}

  CreateDirectory "$APPDATA\FxSound\Logs"
  FileOpen $LogHandle "$LogFile" w
  ${IfNot} ${Errors}
    FileWrite $LogHandle "FxSound NSIS installer log$\r$\n"
    FileWrite $LogHandle "Log file: $LogFile$\r$\n"
    FileClose $LogHandle
  ${EndIf}
FunctionEnd

Function WriteLog
  Exch $LogLine
  DetailPrint "$LogLine"

  FileOpen $LogHandle "$LogFile" a
  ${IfNot} ${Errors}
    FileWrite $LogHandle "$LogLine$\r$\n"
    FileClose $LogHandle
  ${EndIf}

  ClearErrors
  Pop $LogLine
FunctionEnd

Function SelectDriverFiles
  ${If} ${AtLeastWin10}
    StrCpy $DriverDir "$INSTDIR\Drivers\win10\x64"
  ${Else}
    StrCpy $DriverDir "$INSTDIR\Drivers\win7\x64"
  ${EndIf}

  StrCpy $DriverTool "$DriverDir\fxdevcon64.exe"
  StrCpy $DriverInf "$DriverDir\fxvad.inf"
  Push "Selected driver dir: $DriverDir"
  Call WriteLog
FunctionEnd

Function StopFxSound
  Push "Stopping FxSound process if running..."
  Call WriteLog
  nsExec::ExecToStack 'taskkill /IM FxSound.exe /F'
  Pop $ExecCode
  Pop $ExecOutput
  Push "taskkill exit=$ExecCode output=$ExecOutput"
  Call WriteLog
FunctionEnd

Function InstallFxSoundDriver
  Call SelectDriverFiles

  DetailPrint "Removing existing FxSound virtual audio driver, if present..."
  Push "Running: $DriverTool remove *DFX12"
  Call WriteLog
  nsExec::ExecToStack '"$DriverTool" remove *DFX12'
  Pop $ExecCode
  Pop $ExecOutput
  Push "fxdevcon remove *DFX12 exit=$ExecCode output=$ExecOutput"
  Call WriteLog
  Sleep 1000

  DetailPrint "Installing FxSound virtual audio driver..."
  Push "Running: $DriverTool install $DriverInf"
  Call WriteLog
  nsExec::ExecToStack '"$DriverTool" install "$DriverInf"'
  Pop $ExecCode
  Pop $ExecOutput
  Push "fxdevcon install exit=$ExecCode output=$ExecOutput"
  Call WriteLog
  ${If} $ExecCode != 0
    Push "Driver installation failed. exit=$ExecCode output=$ExecOutput"
    Call WriteLog
    MessageBox MB_ICONSTOP "FxSound driver installation failed. fxdevcon exit code: $ExecCode"
    Abort
  ${EndIf}

  Sleep 1000

  DetailPrint "Configuring FxSound virtual audio driver..."
  Push "Running: DfxSetupDrv.exe getguid"
  Call WriteLog
  nsExec::ExecToStack '"$INSTDIR\Apps\DfxSetupDrv.exe" getguid'
  Pop $ExecCode
  Pop $ExecOutput
  Push "DfxSetupDrv getguid exit=$ExecCode output=$ExecOutput"
  Call WriteLog
  ${If} $ExecCode == 0
  ${AndIf} $ExecOutput != ""
    WriteRegStr HKLM "Software\DFX\23\devices" "dfx_guid" "$ExecOutput"
    Push "Wrote registry dfx_guid=$ExecOutput"
    Call WriteLog
  ${EndIf}

  Push "Running: DfxSetupDrv.exe setname"
  Call WriteLog
  nsExec::ExecToStack '"$INSTDIR\Apps\DfxSetupDrv.exe" setname'
  Pop $ExecCode
  Pop $ExecOutput
  Push "DfxSetupDrv setname exit=$ExecCode output=$ExecOutput"
  Call WriteLog

  Push "Running: DfxSetupDrv.exe defaultbuffersize"
  Call WriteLog
  nsExec::ExecToStack '"$INSTDIR\Apps\DfxSetupDrv.exe" defaultbuffersize'
  Pop $ExecCode
  Pop $ExecOutput
  Push "DfxSetupDrv defaultbuffersize exit=$ExecCode output=$ExecOutput"
  Call WriteLog
  ${If} $ExecCode == 0
  ${AndIf} $ExecOutput != ""
    WriteRegStr HKLM "Software\DFX\23\devices" "default_buffer_size" "$ExecOutput"
    Push "Wrote registry default_buffer_size=$ExecOutput"
    Call WriteLog
  ${EndIf}

  Push 'Running: powercfg -REQUESTSOVERRIDE DRIVER "FxSound Audio Enhancer" SYSTEM'
  Call WriteLog
  nsExec::ExecToStack 'powercfg -REQUESTSOVERRIDE DRIVER "FxSound Audio Enhancer" SYSTEM'
  Pop $ExecCode
  Pop $ExecOutput
  Push "powercfg exit=$ExecCode output=$ExecOutput"
  Call WriteLog
FunctionEnd

Function un.UninstallFxSoundDriver
  Call un.SelectDriverFiles

  DetailPrint "Removing FxSound virtual audio driver..."
  Push "Running uninstall: $DriverTool remove"
  Call un.WriteLog
  nsExec::ExecToStack '"$DriverTool" remove'
  Pop $ExecCode
  Pop $ExecOutput
  Push "fxdevcon remove exit=$ExecCode output=$ExecOutput"
  Call un.WriteLog
FunctionEnd

Function un.SelectDriverFiles
  ${If} ${AtLeastWin10}
    StrCpy $DriverDir "$INSTDIR\Drivers\win10\x64"
  ${Else}
    StrCpy $DriverDir "$INSTDIR\Drivers\win7\x64"
  ${EndIf}

  StrCpy $DriverTool "$DriverDir\fxdevcon64.exe"
  StrCpy $DriverInf "$DriverDir\fxvad.inf"
  Push "Selected uninstall driver dir: $DriverDir"
  Call un.WriteLog
FunctionEnd

Function un.StopFxSound
  Push "Stopping FxSound process if running..."
  Call un.WriteLog
  nsExec::ExecToStack 'taskkill /IM FxSound.exe /F'
  Pop $ExecCode
  Pop $ExecOutput
  Push "taskkill exit=$ExecCode output=$ExecOutput"
  Call un.WriteLog
FunctionEnd

Function un.InitLog
  ${un.GetParameters} $0
  ${un.GetOptions} $0 "/LOGPATH=" $LogFile
  ${If} ${Errors}
    ClearErrors
    StrCpy $LogFile "$APPDATA\FxSound\Logs\FxSound_NSIS_uninstall.log"
  ${EndIf}

  CreateDirectory "$APPDATA\FxSound\Logs"
  FileOpen $LogHandle "$LogFile" w
  ${IfNot} ${Errors}
    FileWrite $LogHandle "FxSound NSIS uninstaller log$\r$\n"
    FileWrite $LogHandle "Log file: $LogFile$\r$\n"
    FileClose $LogHandle
  ${EndIf}
FunctionEnd

Function un.WriteLog
  Exch $LogLine
  DetailPrint "$LogLine"

  FileOpen $LogHandle "$LogFile" a
  ${IfNot} ${Errors}
    FileWrite $LogHandle "$LogLine$\r$\n"
    FileClose $LogHandle
  ${EndIf}

  ClearErrors
  Pop $LogLine
FunctionEnd

Function CreateFxSoundShortcut
  Exch $ShortcutPath
  Push "Creating shortcut: $ShortcutPath"
  Call WriteLog
  SetOutPath "$INSTDIR"
  CreateShortcut "$ShortcutPath" "$INSTDIR\FxSound.exe" "" "$INSTDIR\FxSound.exe" 0 SW_SHOWNORMAL "" "FxSound"
  Push "Create shortcut completed: $ShortcutPath"
  Call WriteLog
  Pop $ShortcutPath
FunctionEnd

Function CreateFxSoundUninstallShortcut
  Exch $ShortcutPath
  Push "Creating uninstall shortcut: $ShortcutPath"
  Call WriteLog
  SetOutPath "$INSTDIR"
  CreateShortcut "$ShortcutPath" "$INSTDIR\uninstall.exe" "" "$INSTDIR\uninstall.exe" 0 SW_SHOWNORMAL "" "Uninstall FxSound"
  Push "Create uninstall shortcut completed: $ShortcutPath"
  Call WriteLog
  Pop $ShortcutPath
FunctionEnd

Section "FxSound" SecMain
  SetShellVarContext all
  SetRegView 64

  Call StopFxSound

  SetOutPath "$INSTDIR"
  File "${APP_EXE}"
  File "${FXDIAG_EXE}"
  File "${RESOURCES_DIR}\dfx.ico"
  File "${RESOURCES_DIR}\fxsound.ico"
  File "${RESOURCES_DIR}\Fonts\*.ttf"
  File "${RESOURCES_DIR}\Fonts\*.otf"

  SetOutPath "$INSTDIR\Factsoft"
  File "${RESOURCES_DIR}\Factsoft\*.fac"

  SetOutPath "$INSTDIR\Apps"
  File "${APPS_DIR}\DfxSetupDrv.exe"
  File "${APPS_DIR}\DfxInstall.dll"

  SetOutPath "$INSTDIR\Drivers\win10\x64"
  File "${DRIVERS_DIR}\win10\x64\fxdevcon64.exe"
  File "${DRIVERS_DIR}\win10\x64\fxvad.inf"
  File "${DRIVERS_DIR}\win10\x64\fxvad.sys"
  File "${DRIVERS_DIR}\win10\x64\fxvadntamd64.cat"

  SetOutPath "$INSTDIR\Drivers\win7\x64"
  File "${DRIVERS_DIR}\win7\x64\fxdevcon64.exe"
  File "${DRIVERS_DIR}\win7\x64\fxvad.inf"
  File "${DRIVERS_DIR}\win7\x64\fxvad.sys"
  File "${DRIVERS_DIR}\win7\x64\fxvadntamd64.cat"

  SetOutPath "$APPDATA\FxSound"
  IfFileExists "$APPDATA\FxSound\FxSound.settings" +2 0
    File "${RESOURCES_DIR}\FxSound.settings"

  Call InstallFxSoundDriver

  CreateDirectory "$SMPROGRAMS\FxSound"
  Push "$SMPROGRAMS\FxSound\FxSound.lnk"
  Call CreateFxSoundShortcut
  Push "$SMPROGRAMS\FxSound\Uninstall FxSound.lnk"
  Call CreateFxSoundUninstallShortcut
  Push "$DESKTOP\FxSound.lnk"
  Call CreateFxSoundShortcut
  Push "$SMSTARTUP\FxSound.lnk"
  Call CreateFxSoundShortcut

  WriteRegStr HKLM "${PRODUCT_REG_KEY}" "Path" "$INSTDIR"
  WriteRegStr HKLM "${PRODUCT_REG_KEY}" "Version" "${PRODUCT_VERSION}"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "DisplayName" "${PRODUCT_NAME}"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "DisplayVersion" "${PRODUCT_VERSION}"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "Publisher" "${PRODUCT_PUBLISHER}"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "URLInfoAbout" "${PRODUCT_WEB_SITE}"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\FxSound.exe"
  WriteRegStr HKLM "${PRODUCT_UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKLM "${PRODUCT_UNINSTALL_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${PRODUCT_UNINSTALL_KEY}" "NoRepair" 1

  WriteUninstaller "$INSTDIR\uninstall.exe"

  Push "FxSound installer completed. Log file: $LogFile"
  Call WriteLog
SectionEnd

Section "Launch FxSound" SecLaunch
  SetOutPath "$INSTDIR"
  Exec '"$INSTDIR\FxSound.exe"'
SectionEnd

Section "Uninstall"
  SetShellVarContext all
  SetRegView 64
  Call un.InitLog
  Push "FxSound uninstaller started. Version=${PRODUCT_VERSION}"
  Call un.WriteLog
  Push "Command line: $CMDLINE"
  Call un.WriteLog

  Call un.StopFxSound
  Call un.UninstallFxSoundDriver

  Delete "$SMSTARTUP\FxSound.lnk"
  Delete "$DESKTOP\FxSound.lnk"
  Delete "$SMPROGRAMS\FxSound\FxSound.lnk"
  Delete "$SMPROGRAMS\FxSound\Uninstall FxSound.lnk"
  RMDir "$SMPROGRAMS\FxSound"

  Delete "$INSTDIR\FxSound.exe"
  Delete "$INSTDIR\fxdiag.exe"
  Delete "$INSTDIR\dfx.ico"
  Delete "$INSTDIR\fxsound.ico"
  Delete "$INSTDIR\*.ttf"
  Delete "$INSTDIR\*.otf"
  Delete "$INSTDIR\uninstall.exe"

  RMDir /r "$INSTDIR\Factsoft"
  RMDir /r "$INSTDIR\Apps"
  RMDir /r "$INSTDIR\Drivers"
  RMDir "$INSTDIR"
  RMDir "$PROGRAMFILES64\FxSound LLC"

  DeleteRegKey HKLM "${PRODUCT_UNINSTALL_KEY}"
  DeleteRegKey HKLM "${PRODUCT_REG_KEY}"

  Push "FxSound uninstaller completed. Log file: $LogFile"
  Call un.WriteLog
SectionEnd
