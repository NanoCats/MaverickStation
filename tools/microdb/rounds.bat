@echo off
rem Lists the last rounds.
call "%~dp0\..\bootstrap\python" -m microdb rounds %*
pause
