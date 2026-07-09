@echo off
REM ============================================================
REM  SecureFL-AgroNet - Tests + analyses (Windows)
REM  Dossier de travail fixe : D:\IMAD\sfa
REM  A lancer APRES setup_windows.bat
REM ============================================================
setlocal

set PROJDIR=D:\IMAD\sfa
if not exist "%PROJDIR%\requirements.txt" (
    echo [ERREUR] Dossier projet introuvable : %PROJDIR%
    pause
    exit /b 1
)
cd /d "%PROJDIR%"
echo Dossier de travail : %CD%
echo.

REM --- Activer l'environnement ---
if not exist ".venv\Scripts\activate.bat" (
    echo [ERREUR] Environnement .venv absent. Lancez d'abord setup_windows.bat
    pause
    exit /b 1
)
call .venv\Scripts\activate.bat

REM --- S'assurer que pytest est present (securite) ---
python -c "import pytest" 2>nul
if errorlevel 1 (
    echo Installation de pytest ...
    pip install pytest -q
)

echo.
echo ========================================
echo  NIVEAU 1 : verification du pipeline
echo ========================================
echo.
echo --- Tests unitaires (attendu : 10 passed) ---
python -m pytest tests\ -q
if %errorlevel% neq 0 (
    echo.
    echo [ATTENTION] Des tests ont echoue. Copiez le message et envoyez-le pour diagnostic.
    pause
    exit /b 1
)

echo.
echo --- Test d'integration (boucle federee, 25 rounds) ---
python scripts\smoke.py

echo.
echo ========================================
echo  NIVEAU 2 : analyses du papier
echo ========================================
echo.
echo --- 1/4 : audit vs defenses gradient ---
python scripts\compare.py
echo.
echo --- 2/4 : equite inter-types (3 tiers) ---
python scripts\heterogeneity.py
echo.
echo --- 3/4 : regime severe 40%% byzantins ---
python scripts\severity.py
echo.
echo --- 4/4 : matrice complete attaques x defenses ---
python scripts\run_experiments.py

echo.
echo ===== Termine. Resultats affiches ci-dessus. =====
echo Le fichier results\matrix_synthetic.json a ete cree.
echo.
pause
