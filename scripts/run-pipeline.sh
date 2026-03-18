#!/bin/bash
#
# =============================================================================
#  LOCAL CI/CD PIPELINE SIMULATOR
# =============================================================================
#
#  This script simulates EXACTLY what happens in a real CI/CD pipeline
#  (GitHub Actions, Jenkins, GitLab CI) but runs on your local machine.
#
#  The Pipeline Stages:
#
#   ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐
#   │ 1.SOURCE │──>│ 2.BUILD  │──>│ 3.TEST   │──>│ 4.STAGE  │──>│ 5.DEPLOY │
#   │ (verify) │   │(install) │   │(unit+int)│   │(preview) │   │ (ship!)  │
#   └──────────┘   └──────────┘   └──────────┘   └──────────┘   └──────────┘
#
#  KEY CONCEPT: If ANY stage fails, the pipeline STOPS immediately.
#  This prevents broken code from reaching production.
#
#  Usage:
#    chmod +x scripts/run-pipeline.sh
#    ./scripts/run-pipeline.sh
#
# =============================================================================

set -e  # EXIT IMMEDIATELY if any command fails (this is critical for pipelines!)

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color
BOLD='\033[1m'

# Track timing
PIPELINE_START=$(date +%s)

# Ensure we're in the project root
cd "$(dirname "$0")/.."
PROJECT_DIR=$(pwd)

# ===========================================================================
# HELPER FUNCTIONS
# ===========================================================================

stage_header() {
    echo ""
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}${CYAN}  STAGE: $1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
}

pass() {
    echo -e "  ${GREEN}✓ PASSED${NC}: $1"
}

fail() {
    echo -e "  ${RED}✗ FAILED${NC}: $1"
    echo ""
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${RED}  PIPELINE FAILED at stage: $2${NC}"
    echo -e "${RED}  The pipeline STOPPED. No further stages will run.${NC}"
    echo -e "${RED}  Fix the issue and run the pipeline again.${NC}"
    echo -e "${RED}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    exit 1
}

# ===========================================================================
# PIPELINE START
# ===========================================================================

echo ""
echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BOLD}${CYAN}║           CI/CD PIPELINE - Starting...                  ║${NC}"
echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  Project:   ${PROJECT_DIR}"
echo -e "  Timestamp: $(date '+%Y-%m-%d %H:%M:%S')"
echo -e "  Python:    $(python3 --version 2>/dev/null || python --version 2>/dev/null || echo 'NOT FOUND')"

# ===========================================================================
# STAGE 1: SOURCE (Verify source code)
# ===========================================================================

stage_header "1/5 - SOURCE (Verify Project Structure)"
echo "  Checking that all required files exist..."

REQUIRED_FILES=(
    "app/__init__.py"
    "app/calculator.py"
    "app/api.py"
    "tests/unit/test_calculator.py"
    "tests/integration/test_api.py"
    "requirements.txt"
)

ALL_FOUND=true
for file in "${REQUIRED_FILES[@]}"; do
    if [ -f "$file" ]; then
        echo -e "    ${GREEN}✓${NC} $file"
    else
        echo -e "    ${RED}✗${NC} $file  ${RED}(MISSING!)${NC}"
        ALL_FOUND=false
    fi
done

if [ "$ALL_FOUND" = true ]; then
    pass "All source files present"
else
    fail "Missing required files" "SOURCE"
fi

# ===========================================================================
# STAGE 2: BUILD (Install dependencies)
# ===========================================================================

stage_header "2/5 - BUILD (Install Dependencies)"
echo "  Installing Python dependencies from requirements.txt..."
echo ""

# Detect python command
PYTHON_CMD="python3"
if ! command -v python3 &> /dev/null; then
    PYTHON_CMD="python"
fi

if $PYTHON_CMD -m pip install -r requirements.txt --quiet 2>&1; then
    pass "Dependencies installed successfully"
else
    fail "Failed to install dependencies" "BUILD"
fi

# ===========================================================================
# STAGE 3: TEST (Unit Tests + Integration Tests)
# ===========================================================================
#
#  This is the MOST IMPORTANT stage!
#  Tests are split into two sub-stages:
#
#    3a. Unit Tests      - fast, test individual functions
#    3b. Integration Tests - slower, test full API endpoints
#
#  Unit tests run FIRST. If they fail, integration tests are SKIPPED.
#  This is called "fail fast" -- don't waste time on slower tests
#  if the fast ones already found a bug.
#

# --- STAGE 3a: UNIT TESTS ---

stage_header "3a/5 - TEST: Unit Tests (fast, isolated)"
echo "  Running unit tests against calculator.py..."
echo "  These test individual functions WITHOUT starting a server."
echo ""

UNIT_START=$(date +%s)

if $PYTHON_CMD -m pytest tests/unit/ -v --tb=short 2>&1; then
    UNIT_END=$(date +%s)
    UNIT_TIME=$((UNIT_END - UNIT_START))
    echo ""
    pass "Unit tests passed (${UNIT_TIME}s)"
else
    UNIT_END=$(date +%s)
    UNIT_TIME=$((UNIT_END - UNIT_START))
    echo ""
    echo -e "  ${YELLOW}Hint: A unit test failed. Look at the FAILED line above.${NC}"
    echo -e "  ${YELLOW}      Check calculator.py -- did you change a function?${NC}"
    fail "Unit tests failed (${UNIT_TIME}s)" "TEST (Unit)"
fi

# --- STAGE 3b: INTEGRATION TESTS ---

stage_header "3b/5 - TEST: Integration Tests (slower, full API)"
echo "  Running integration tests against the API endpoints..."
echo "  These start a REAL server and make REAL HTTP requests."
echo ""

INT_START=$(date +%s)

if $PYTHON_CMD -m pytest tests/integration/ -v --tb=short 2>&1; then
    INT_END=$(date +%s)
    INT_TIME=$((INT_END - INT_START))
    echo ""
    pass "Integration tests passed (${INT_TIME}s)"
else
    INT_END=$(date +%s)
    INT_TIME=$((INT_END - INT_START))
    echo ""
    echo -e "  ${YELLOW}Hint: Integration test failed. The API endpoint is broken.${NC}"
    echo -e "  ${YELLOW}      Check api.py -- is the routing or response correct?${NC}"
    fail "Integration tests failed (${INT_TIME}s)" "TEST (Integration)"
fi

# ===========================================================================
# STAGE 4: STAGE (Simulated staging deploy)
# ===========================================================================

stage_header "4/5 - STAGE (Deploy to Staging)"
echo "  In a real pipeline, this would:"
echo "    - Build a Docker image"
echo "    - Push to a container registry"
echo "    - Deploy to a staging environment"
echo "    - Run smoke tests against staging"
echo ""
echo "  [Simulating staging deployment...]"
sleep 1
echo -e "    ${GREEN}✓${NC} Docker image built:  calculator-api:$(date +%Y%m%d-%H%M%S)"
echo -e "    ${GREEN}✓${NC} Pushed to registry:  registry.example.com/calculator-api"
echo -e "    ${GREEN}✓${NC} Deployed to staging: https://staging.example.com"
echo ""
pass "Staging deployment successful"

# ===========================================================================
# STAGE 5: DEPLOY (Simulated production deploy)
# ===========================================================================

stage_header "5/5 - DEPLOY (Deploy to Production)"
echo "  In a real pipeline, this would:"
echo "    - Wait for manual approval (optional)"
echo "    - Deploy to production (rolling update / blue-green)"
echo "    - Run smoke tests against production"
echo "    - Monitor for errors"
echo ""
echo "  [Simulating production deployment...]"
sleep 1
echo -e "    ${GREEN}✓${NC} Deployed to production: https://api.example.com"
echo -e "    ${GREEN}✓${NC} Health check passed:    GET /health -> 200 OK"
echo -e "    ${GREEN}✓${NC} Monitoring active:      Prometheus + Grafana"
echo ""
pass "Production deployment successful"

# ===========================================================================
# PIPELINE COMPLETE
# ===========================================================================

PIPELINE_END=$(date +%s)
TOTAL_TIME=$((PIPELINE_END - PIPELINE_START))

echo ""
echo -e "${GREEN}╔══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║                                                          ║${NC}"
echo -e "${GREEN}║         ✓  PIPELINE PASSED SUCCESSFULLY!  ✓             ║${NC}"
echo -e "${GREEN}║                                                          ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  Total time: ${TOTAL_TIME}s"
echo ""
echo -e "  ${BOLD}Pipeline Summary:${NC}"
echo -e "    ${GREEN}✓${NC} Source     - Project structure verified"
echo -e "    ${GREEN}✓${NC} Build      - Dependencies installed"
echo -e "    ${GREEN}✓${NC} Unit Tests - All functions working correctly"
echo -e "    ${GREEN}✓${NC} Int. Tests - All API endpoints responding correctly"
echo -e "    ${GREEN}✓${NC} Staging    - Deployed and smoke-tested"
echo -e "    ${GREEN}✓${NC} Production - Live and healthy"
echo ""
