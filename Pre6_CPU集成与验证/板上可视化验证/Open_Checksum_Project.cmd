@echo off
setlocal
set "DEMO_PYTHON=C:\Users\Donson\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if exist "%DEMO_PYTHON%" (
  "%DEMO_PYTHON%" -B -X utf8 "%~dp0open_demo.py"
) else (
  py -3 -B -X utf8 "%~dp0open_demo.py"
)
if errorlevel 1 pause
endlocal
