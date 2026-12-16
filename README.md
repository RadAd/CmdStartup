<img src="CmdStartup.ico" width=32/> CmdStartup
==========

Run a startup script whenever `cmd.exe` opens.

![Windows](https://img.shields.io/badge/platform-Windows-blue)
[![Release](https://img.shields.io/github/v/release/RadAd/CmdStartup)](https://github.com/RadAd/CmdStartup/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/RadAd/CmdStartup/total)](https://github.com/RadAd/CmdStartup/releases/latest)
[![commits-since](https://img.shields.io/github/commits-since/RadAd/CmdStartup/latest)](https://github.com/RadAd/CmdStartup/commits/main)
[![Build](https://img.shields.io/github/actions/workflow/status/RadAd/CmdStartup/release.yml?logo=github)](https://github.com/RadAd/CmdStartup/actions/workflows/release.yml)

Details
-------

`Cmd.exe` can be configured to run a command when it starts. This is set in the `Autorun` value of the
following registry key:
- `HKCU\Software\Microsoft\Command Processor` when installed for the current user
- `HKLM\Software\Microsoft\Command Processor` when installed for all users

This installer sets up that value to call your startup script.

If another program already uses `Autorun`, setup shows you its command and asks before replacing it. To keep
using it, add the command to your startup script. Uninstalling only removes the value if it still calls your
startup script.

Install
-------
[CmdStartupSetup.exe](https://github.com/RadAd/CmdStartup/releases/latest/download/CmdStartupSetup.exe)

From command line:
```
curl -f#LO https://github.com/RadAd/CmdStartup/releases/latest/download/CmdStartupSetup.exe && start "" /Wait CmdStartupSetup.exe && del CmdStartupSetup.exe
```

The default location of the startup script is:
- `%USERPROFILE%\CmdStartup.bat` when installed for the current user
- `%ProgramFiles%\RadSoft\CmdStartup\CmdStartup.bat` when installed for all users

You can choose another location during setup. An existing script is never overwritten, and it is kept when you
uninstall.

To install silently for the current user, with an optional script location:
```
CmdStartupSetup.exe /VERYSILENT /SUPPRESSMSGBOXES /CURRENTUSER /SCRIPT="C:\Scripts\CmdStartup.bat"
```
A silent install stops without changing anything if another program already uses `Autorun`.

Usage
-----

Use the *Edit CmdStartup* shortcut in the Start menu to edit your startup script, and add your commands to the
end. For example:
```
doskey ls=dir $*
prompt $P$_$G
```

Changes take effect in new `cmd.exe` windows.

`Autorun` also applies to `cmd /c`, which other programs use to run commands. Keep the check at the top of the
script so that your commands only run in interactive windows.

To start `cmd.exe` without the startup script, eg if it has an error, use `cmd /d`.

Modular startup scripts
-----------------------

CmdStartup only sets up a single startup script. To split your startup into modules, and for other
enhancements to `cmd.exe`, see [RadCmdPlus](https://github.com/RadAd/RadCmdPlus). Once it is installed,
call it from your startup script:
```
@call "%LOCALAPPDATA%\Programs\RadSoft\RadCmdPlus\CmdStartup.bat"
```
