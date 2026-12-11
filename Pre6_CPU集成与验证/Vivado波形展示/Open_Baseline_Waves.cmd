@echo off
setlocal
set "PRE6_WAVE_PY=C:\Users\Donson\.cache\codex-runtimes\codex-primary-runtime\dependencies\python\python.exe"
if not exist "%PRE6_WAVE_PY%" set "PRE6_WAVE_PY=python"
"%PRE6_WAVE_PY%" -B "%~dp0open_waveforms.py"
if errorlevel 1 pause
