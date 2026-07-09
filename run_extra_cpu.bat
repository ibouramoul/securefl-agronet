@echo off
setlocal
set PROJDIR=D:\IMAD\sfa
cd /d "%PROJDIR%"
echo Dossier de travail : %CD%
echo.
if not exist ".venv\Scripts\activate.bat" ( echo [ERREUR] .venv absent & pause & exit /b 1 )
call .venv\Scripts\activate.bat
echo ========================================
echo  RESULTATS COMPLEMENTAIRES
echo  Table 2 (supervise vs pseudo-label) + courbe detection/budget
echo ========================================
python scripts\run_plantvillage_extra.py --config configs\plantvillage_cpu.yaml --seeds 42 43 44
echo.
pause
