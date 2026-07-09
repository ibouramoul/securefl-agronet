@echo off
REM ============================================================
REM  SecureFL-AgroNet - Installation automatique (Windows)
REM  Dossier de travail fixe : D:\IMAD\sfa
REM ============================================================
setlocal

REM --- 0. Se placer dans le dossier du projet (peu importe d'ou on lance) ---
set PROJDIR=D:\IMAD\sfa
if not exist "%PROJDIR%\requirements.txt" (
    echo [ERREUR] Dossier projet introuvable ou incomplet : %PROJDIR%
    echo Verifiez que le dossier sfa se trouve bien dans D:\IMAD
    echo et qu'il contient requirements.txt
    pause
    exit /b 1
)
cd /d "%PROJDIR%"
echo Dossier de travail : %CD%
echo.

echo ===== SecureFL-AgroNet : installation =====
echo.

REM --- 1. Trouver Python (essaie 'py' puis 'python') ---
where py >nul 2>nul
if %errorlevel%==0 (
    set PYCMD=py
) else (
    where python >nul 2>nul
    if %errorlevel%==0 (
        set PYCMD=python
    ) else (
        echo [ERREUR] Python introuvable.
        echo Installez Python depuis https://www.python.org/downloads/windows/
        echo en cochant "Add python.exe to PATH", puis relancez ce script.
        pause
        exit /b 1
    )
)

echo Python detecte via la commande : %PYCMD%
%PYCMD% --version
echo.

REM --- 2. Creer l'environnement virtuel ---
if not exist ".venv\" (
    echo Creation de l'environnement virtuel .venv ...
    %PYCMD% -m venv .venv
) else (
    echo Environnement .venv deja present.
)

REM --- 3. Activer et installer les dependances ---
echo Installation des dependances (NumPy, etc.) ...
call .venv\Scripts\activate.bat
python -m pip install --upgrade pip
pip install -r requirements.txt

echo.
echo ===== Installation terminee =====
echo.
echo Pour verifier que tout fonctionne, lancez maintenant :  run_tests.bat
echo.
pause
