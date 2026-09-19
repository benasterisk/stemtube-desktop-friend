@echo off
REM ============================================================================
REM  Lance CE dossier (D:\stemtube-desktop-friend, branche port/r2-backport)
REM  dans une fenetre desktop, en GPU.
REM
REM  - Emprunte le venv de l'app Friend installee (torch cu124). Non modifie.
REM  - Donnees isolees dans C:\Users\benas\Documents\stemtube-test\data-friend
REM    => ta bibliotheque de production n'est pas touchee, la liste demarre VIDE.
REM
REM  Pour revenir a l'etat d'avant :  git switch main
REM ============================================================================

setlocal
set "PYEXE=%LOCALAPPDATA%\StemTube Desktop Friend\stemtube-backend-friend\venv\Scripts\python.exe"
set "STEMTUBE_DATA_DIR=%USERPROFILE%\Documents\stemtube-test\data-friend"

if not exist "%PYEXE%" (
  echo [ERREUR] Python introuvable : "%PYEXE%"
  pause
  exit /b 1
)
if not exist "%STEMTUBE_DATA_DIR%" mkdir "%STEMTUBE_DATA_DIR%"

for /f %%b in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "BR=%%b"
echo ============================================================
echo  StemTube FRIEND - TEST   (branche : %BR%)
echo  Donnees : %STEMTUBE_DATA_DIR%   (isolees de la prod)
echo ============================================================
echo.

cd /d "%~dp0"
"%PYEXE%" launcher.py

echo.
echo [Serveur arrete]
pause
endlocal
