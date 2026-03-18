@echo off
REM =============================================================================
REM  LOCAL CI/CD PIPELINE SIMULATOR (Windows)
REM =============================================================================
REM
REM  This script simulates a real CI/CD pipeline on your local Windows machine.
REM
REM  The Pipeline Stages:
REM
REM   [1.SOURCE] --> [2.BUILD] --> [3.TEST] --> [4.STAGE] --> [5.DEPLOY]
REM
REM  KEY CONCEPT: If ANY stage fails, the pipeline STOPS immediately.
REM
REM  Usage: run-pipeline.bat  (from the lab-pipeline folder)
REM
REM =============================================================================

setlocal enabledelayedexpansion
cd /d "%~dp0\.."

echo.
echo ============================================================
echo           CI/CD PIPELINE - Starting...
echo ============================================================
echo.
echo   Project:   %CD%
echo   Timestamp: %DATE% %TIME%
python --version 2>nul
echo.

REM ===========================================================================
REM STAGE 1: SOURCE (Verify source code)
REM ===========================================================================

echo.
echo ----------------------------------------------------------
echo   STAGE 1/5 - SOURCE (Verify Project Structure)
echo ----------------------------------------------------------
echo.
echo   Checking that all required files exist...

set "ALL_FOUND=1"

if exist "app\__init__.py" (echo     [OK] app\__init__.py) else (echo     [MISSING] app\__init__.py & set "ALL_FOUND=0")
if exist "app\calculator.py" (echo     [OK] app\calculator.py) else (echo     [MISSING] app\calculator.py & set "ALL_FOUND=0")
if exist "app\api.py" (echo     [OK] app\api.py) else (echo     [MISSING] app\api.py & set "ALL_FOUND=0")
if exist "tests\unit\test_calculator.py" (echo     [OK] tests\unit\test_calculator.py) else (echo     [MISSING] tests\unit\test_calculator.py & set "ALL_FOUND=0")
if exist "tests\integration\test_api.py" (echo     [OK] tests\integration\test_api.py) else (echo     [MISSING] tests\integration\test_api.py & set "ALL_FOUND=0")
if exist "requirements.txt" (echo     [OK] requirements.txt) else (echo     [MISSING] requirements.txt & set "ALL_FOUND=0")

if "%ALL_FOUND%"=="0" (
    echo.
    echo   [FAILED] Missing required files!
    echo   PIPELINE STOPPED at stage: SOURCE
    exit /b 1
)

echo.
echo   [PASSED] All source files present
echo.

REM ===========================================================================
REM STAGE 2: BUILD (Install dependencies)
REM ===========================================================================

echo.
echo ----------------------------------------------------------
echo   STAGE 2/5 - BUILD (Install Dependencies)
echo ----------------------------------------------------------
echo.
echo   Installing Python dependencies from requirements.txt...
echo.

python -m pip install -r requirements.txt --quiet
if errorlevel 1 (
    echo.
    echo   [FAILED] Could not install dependencies!
    echo   PIPELINE STOPPED at stage: BUILD
    exit /b 1
)

echo.
echo   [PASSED] Dependencies installed successfully
echo.

REM ===========================================================================
REM STAGE 3a: UNIT TESTS
REM ===========================================================================

echo.
echo ----------------------------------------------------------
echo   STAGE 3a/5 - TEST: Unit Tests (fast, isolated)
echo ----------------------------------------------------------
echo.
echo   Running unit tests against calculator.py...
echo   These test individual functions WITHOUT starting a server.
echo.

python -m pytest tests/unit/ -v --tb=short
if errorlevel 1 (
    echo.
    echo   [FAILED] Unit tests failed!
    echo   Hint: Look at the FAILED line above.
    echo         Check calculator.py -- did you change a function?
    echo   PIPELINE STOPPED at stage: TEST (Unit)
    exit /b 1
)

echo.
echo   [PASSED] Unit tests passed
echo.

REM ===========================================================================
REM STAGE 3b: INTEGRATION TESTS
REM ===========================================================================

echo.
echo ----------------------------------------------------------
echo   STAGE 3b/5 - TEST: Integration Tests (full API)
echo ----------------------------------------------------------
echo.
echo   Running integration tests against the API endpoints...
echo   These start a REAL server and make REAL HTTP requests.
echo.

python -m pytest tests/integration/ -v --tb=short
if errorlevel 1 (
    echo.
    echo   [FAILED] Integration tests failed!
    echo   Hint: The API endpoint is broken.
    echo         Check api.py -- is the routing or response correct?
    echo   PIPELINE STOPPED at stage: TEST (Integration)
    exit /b 1
)

echo.
echo   [PASSED] Integration tests passed
echo.

REM ===========================================================================
REM STAGE 4: STAGE
REM ===========================================================================

echo.
echo ----------------------------------------------------------
echo   STAGE 4/5 - STAGE (Deploy to Staging)
echo ----------------------------------------------------------
echo.
echo   [Simulating staging deployment...]
echo     [OK] Docker image built
echo     [OK] Pushed to registry
echo     [OK] Deployed to staging
echo.
echo   [PASSED] Staging deployment successful
echo.

REM ===========================================================================
REM STAGE 5: DEPLOY
REM ===========================================================================

echo.
echo ----------------------------------------------------------
echo   STAGE 5/5 - DEPLOY (Deploy to Production)
echo ----------------------------------------------------------
echo.
echo   [Simulating production deployment...]
echo     [OK] Deployed to production
echo     [OK] Health check passed
echo     [OK] Monitoring active
echo.
echo   [PASSED] Production deployment successful
echo.

REM ===========================================================================
REM PIPELINE COMPLETE
REM ===========================================================================

echo.
echo ============================================================
echo.
echo        PIPELINE PASSED SUCCESSFULLY!
echo.
echo ============================================================
echo.
echo   Pipeline Summary:
echo     [PASSED] Source     - Project structure verified
echo     [PASSED] Build     - Dependencies installed
echo     [PASSED] Unit Tests - All functions working correctly
echo     [PASSED] Int. Tests - All API endpoints responding correctly
echo     [PASSED] Staging    - Deployed and smoke-tested
echo     [PASSED] Production - Live and healthy
echo.

endlocal
