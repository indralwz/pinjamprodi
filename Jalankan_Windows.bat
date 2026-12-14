@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 goto pythoncmd
py -3 run_demo.py
goto end
:pythoncmd
where python >nul 2>&1
if errorlevel 1 goto missing
python run_demo.py
goto end
:missing
echo Pasang Python 3.12 dengan opsi Add Python to PATH terlebih dahulu.
:end
pause
endlocal
