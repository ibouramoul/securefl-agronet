@echo off
setlocal
REM ============================================================
REM  SecureFL-AgroNet - PlantVillage sur CPU (config allegee)
REM  Dossier fixe : D:\IMAD\sfa  |  Environnement : .venv-torch
REM ============================================================
set PROJDIR=D:\IMAD\sfa
cd /d "%PROJDIR%"
echo Dossier de travail : %CD%
echo.

if not exist ".venv-torch\Scripts\activate.bat" (
    echo [ERREUR] Environnement .venv-torch absent.
    echo Lancez d'abord setup_plantvillage_windows.bat ^(necessite Python 3.12^)
    pause
    exit /b 1
)
call .venv-torch\Scripts\activate.bat

if not exist "data\plantvillage\" (
    echo [ERREUR] Dossier data\plantvillage introuvable.
    echo Telechargez PlantVillage et copiez raw\color vers data\plantvillage
    pause
    exit /b 1
)

echo ========================================
echo  Test rapide ^(1 seed, ~10 min la 1ere fois^)
echo ========================================
python scripts\run_plantvillage.py --config configs\plantvillage_cpu.yaml --seeds 42
echo.
echo Si le test ci-dessus a fonctionne, lancez le run complet 3 seeds :
echo   python scripts\run_plantvillage.py --config configs\plantvillage_cpu.yaml --seeds 42 43 44
echo.
pause
