@echo off
rem Stops the local database.
call "%~dp0\..\bootstrap\python" -m microdb stop %*
pause
