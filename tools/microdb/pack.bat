@echo off
rem Zips the database, the data folder and the configs into db\packs, to move the server.
call "%~dp0\..\bootstrap\python" -m microdb pack %*
pause
