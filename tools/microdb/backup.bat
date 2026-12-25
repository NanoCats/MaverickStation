@echo off
rem Saves a database backup to db\backups.
call "%~dp0\..\bootstrap\python" -m microdb backup %*
pause
