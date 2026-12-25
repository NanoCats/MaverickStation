@echo off
rem Loads a pack. Drop the pack .zip on this file.
call "%~dp0\..\bootstrap\python" -m microdb unpack %*
pause
