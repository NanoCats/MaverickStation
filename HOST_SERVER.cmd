@echo off
rem Hosts the game with the local database: starts it, runs the server, backs it up and stops it when Dream Daemon closes.
call "%~dp0\tools\bootstrap\python" -m microdb host %*
pause
