@echo off
rem Loads the newest database backup, or the .sql file dropped on this file.
call "%~dp0\..\bootstrap\python" -m microdb restore %*
pause
