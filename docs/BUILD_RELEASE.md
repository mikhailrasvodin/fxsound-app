# Build and release notes

This repository builds the FxSound desktop application, but a working local run
also depends on the FxSound virtual audio driver installed by the official
installer.

## Prerequisites

- Visual Studio 2022 with the C++ desktop workload.
- Windows SDK.
- JUCE 6.1.6 for x64 and x86 builds.
- A JUCE checkout available at the paths referenced by the Visual Studio
  projects. In this workspace the project builds with `C:\JUCE` and the
  `D:\JUCE` junction pointing to it.
- The official FxSound installation, so the `FxSound Audio Enhancer` virtual
  audio driver is present.
- Advanced Installer if you need to build the `.aip` installer projects.
- NSIS if you need to build the free installer prototype under
  `Installer/nsis`.

## Build the app

From a Developer PowerShell or a shell with MSBuild on `PATH`:

```powershell
MSBuild fxsound\Project\FxSound.sln /m /p:Configuration=Debug /p:Platform=x64 /v:minimal
MSBuild fxsound\Project\FxSound.sln /m /p:Configuration=Release /p:Platform=x64 /v:minimal
```

The x64 executable is written to:

```text
bin\x64\FxSound.exe
```

The `Factsoft` factory preset folder must sit next to `FxSound.exe`. The app
loads factory presets from the executable directory, so it does not depend on
the process working directory.

## Version metadata

Keep these files in sync when changing the product version:

- `fxsound/Project/FxSound_App.vcxproj`
- `fxsound/Project/resources.rc`
- `Installer/fxsound.aip`
- `Installer/fxsound.arm64.aip`
- `Installer/fxsound_update.aip`
- `Installer/fxsound_update.arm64.aip`

For this branch the app version is `1.2.10.0`.

## Build the installer

The installer definitions are Advanced Installer projects under `Installer/`.
Use Advanced Installer Professional or its command line tool to build the
needed project, for example:

```powershell
AdvancedInstaller.com /build Installer\fxsound.aip
```

Before publishing an installer, verify that it includes:

- `FxSound.exe`
- `Factsoft\*.fac`
- the virtual audio driver package handled by the installer project
- matching version metadata in the app resources and installer project

## Build the NSIS installer

The NSIS installer script is:

```text
Installer\nsis\fxsound.nsi
```

Build it with:

```powershell
powershell -ExecutionPolicy Bypass -File Installer\nsis\build.ps1
```

The script currently packages the x64 app from `bin\x64` and writes the
installer to:

```text
Installer\nsis\Output\fxsound_setup_1.2.10.0_x64.exe
```

The NSIS package uses the tracked Version14 driver files:

```text
Installer\Drivers\Version14\win10\x64
Installer\Drivers\Version14\win7\x64
```

The x64 Version14 driver catalog and driver binary are signed by Microsoft
Windows Hardware Compatibility Publisher. The helper executables and final
installer executable still need release-time code signing before public
distribution.

To run the NSIS installer with an explicit diagnostic log:

```powershell
.\Installer\nsis\Output\fxsound_setup_1.2.10.0_x64.exe /LOGPATH="$env:TEMP\fxsound-nsis-install.log"
```

If `/LOGPATH=` is not provided, the installer writes to:

```text
%ProgramData%\FxSound\Logs\FxSound_NSIS_install.log
```

The uninstaller accepts the same option and otherwise writes to:

```text
%ProgramData%\FxSound\Logs\FxSound_NSIS_uninstall.log
```

## Release from a fork

1. Create a feature branch in the fork.
2. Commit only intentional files. Do not commit local IDE folders such as
   `.idea/`.
3. Push the branch to the fork.
4. Open a pull request from the fork branch to the upstream repository.
5. For a personal GitHub release, create a tag from the release commit and
   attach the built installer artifact to the release page.
