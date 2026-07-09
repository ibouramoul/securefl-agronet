@echo off
setlocal enabledelayedexpansion
REM ============================================================
REM  SecureFL-AgroNet - Preparation PlantVillage (Windows)
REM  Dossier de travail fixe : D:\IMAD\sfa
REM  NIVEAU 3 : necessite Python 3.10-3.12 (PAS 3.14)
REM ============================================================

set PROJDIR=D:\IMAD\sfa
if not exist "%PROJDIR%\requirements.txt" (
    echo [ERREUR] Dossier projet introuvable : %PROJDIR%
    pause
    exit /b 1
)
cd /d "%PROJDIR%"
echo Dossier de travail : %CD%
echo.

echo ========================================
echo  NIVEAU 3 : PlantVillage + MobileNetV2
echo ========================================
echo.

REM --- 1. Chercher un Python compatible PyTorch (3.12, 3.11 ou 3.10) ---
set "PYOK="
for %%V in (3.12 3.11 3.10) do (
    if not defined PYOK (
        py -%%V --version >nul 2>nul
        if not errorlevel 1 set "PYOK=%%V"
    )
)

if not defined PYOK (
    echo [ATTENTION] Aucun Python 3.10-3.12 trouve sur cette machine.
    echo.
    echo PyTorch ne supporte pas encore Python 3.14. Deux options :
    echo.
    echo   OPTION A ^(recommandee^) : installer Python 3.12 A COTE de 3.14
    echo     1. https://www.python.org/downloads/release/python-3128/
    echo     2. "Windows installer 64-bit", cocher "Add python.exe to PATH"
    echo     3. Relancer ce script.
    echo.
    echo   OPTION B : rester sur les niveaux 1-2 ^(analyses synthetiques^),
    echo              qui suffisent a valider tous les mecanismes du papier.
    echo.
    pause
    exit /b 1
)

echo Python compatible detecte : version !PYOK!  ^(via py -!PYOK!^)
echo.

REM --- 2. Environnement dedie PlantVillage ---
if not exist ".venv-torch\" (
    echo Creation de l'environnement .venv-torch avec Python !PYOK! ...
    py -!PYOK! -m venv .venv-torch
)
call .venv-torch\Scripts\activate.bat
python -m pip install --upgrade pip

echo.
echo Installation de PyTorch + dependances ^(plusieurs minutes^) ...
pip install -r requirements.txt
pip install torch==2.1.0 torchvision==0.16.0

echo.
python -c "import torch; print('PyTorch', torch.__version__, '| CUDA:', torch.cuda.is_available())"

echo.
echo --- 3. Jeu de donnees PlantVillage ---
if exist "data\plantvillage\" (
    echo Dossier data\plantvillage deja present.
) else (
    echo Le jeu PlantVillage doit etre telecharge manuellement :
    echo   1. https://github.com/spMohanty/PlantVillage-Dataset
    echo   2. Bouton vert "Code" puis "Download ZIP"
    echo   3. Decompresser, copier  raw\color  vers  D:\IMAD\sfa\data\plantvillage
    echo      ^(data\plantvillage doit contenir 38 sous-dossiers^)
)

echo.
echo ===== Preparation terminee =====
echo.
echo   Test rapide ^(2-3 min^) :
echo     python scripts\run_plantvillage.py --quick
echo.
echo   Run complet ^(long, GPU recommande^) :
echo     python scripts\run_plantvillage.py --config configs\plantvillage.yaml --seeds 42 43 44
echo.
pause
