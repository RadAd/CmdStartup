@echo off

Rem Will cmd enter interactive mode? Walk the switches in order: the first
Rem /C or /R (run and exit) or /K (stay) decides; everything after it is the
Rem command, so a "/C" inside a /K command does not count.
Rem Handles /C at end of line, /c"cmd", /ccmd and combined switches like /Q/C.
Rem Delayed expansion so quotes and & | < > in CMDCMDLINE are never parsed as syntax
setlocal EnableDelayedExpansion
set "_= !CMDCMDLINE!"
Rem quotes become spaces so "cmd.exe"/c and /c"cmd" split like /c cmd
set "_=!_:"= !"
:CmdStartupNextSwitch
Rem must test defined first: !_:...! on an undefined _ yields the literal modifier text
if not defined _ goto :CmdStartupInteractive
if "!_:* /=!" == "!_!" goto :CmdStartupInteractive
set "_=!_:* /=!"
if /I "!_:~0,1!" == "C" goto :eof
if /I "!_:~0,1!" == "R" goto :eof
if /I "!_:~0,1!" == "K" goto :CmdStartupInteractive
Rem other switch (/D /Q /E:ON ...): if another switch follows without a space, split it off
set "_=!_:~1!"
if "!_:~0,1!" == "/" set "_= !_!"
goto :CmdStartupNextSwitch
:CmdStartupInteractive
endlocal

Rem For modular startup scripts install RadCmdPlus (https://github.com/RadAd/RadCmdPlus)
Rem and uncomment the following line:
Rem call "%LOCALAPPDATA%\Programs\RadSoft\RadCmdPlus\CmdStartup.bat"

echo.
echo CmdStartup installed
echo See %0
