@echo off
setlocal
set PROJDIR=D:\IMAD\sfa
cd /d "%PROJDIR%"
echo Dossier de travail : %CD%
echo.
if not exist ".venv\Scripts\activate.bat" (
    echo [ERREUR] Environnement .venv absent.
    pause
    exit /b 1
)
call .venv\Scripts\activate.bat
echo ========================================
echo  COMPARAISON DES DEFENSES sur PlantVillage
echo  (le tableau central du papier)
echo ========================================
python scripts\run_plantvillage_comparison.py --config configs\plantvillage_cpu.yaml --seeds 42 43 44
echo.
pause
