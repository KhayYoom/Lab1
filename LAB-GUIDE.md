# CI/CD Pipeline Lab - Hands-On Guide

## What You'll Learn

By completing this lab, you will understand:
- How a CI/CD pipeline works stage by stage
- What unit tests are and why they run first
- What integration tests are and why they run second
- How "fail fast" works (pipeline stops on first failure)
- How to intentionally break and fix the pipeline

---

## Project Structure

```
lab-pipeline/
│
├── app/                          THE APPLICATION
│   ├── __init__.py
│   ├── calculator.py             Core business logic (functions)
│   └── api.py                    REST API server (endpoints)
│
├── tests/                        THE TESTS (pipeline stage 3)
│   ├── unit/
│   │   └── test_calculator.py    Unit tests (test functions directly)
│   └── integration/
│       └── test_api.py           Integration tests (test API endpoints)
│
├── scripts/                      PIPELINE RUNNERS
│   ├── run-pipeline.sh           Local pipeline (Linux/WSL/Mac)
│   └── run-pipeline.bat          Local pipeline (Windows CMD)
│
├── .github/workflows/
│   └── ci-pipeline.yml           Real GitHub Actions pipeline
│
├── Dockerfile                    Container for deployment stages
├── requirements.txt              Python dependencies
├── pytest.ini                    Test configuration
└── LAB-GUIDE.md                  This file!
```

---

## How the Pipeline Maps to the Files

```
┌──────────┐   ┌──────────┐   ┌───────────────┐   ┌──────────┐   ┌──────────┐
│ 1.SOURCE │──>│ 2.BUILD  │──>│   3.TEST      │──>│ 4.STAGE  │──>│ 5.DEPLOY │
│          │   │          │   │               │   │          │   │          │
│ Check    │   │ pip      │   │ 3a. Unit      │   │ Docker   │   │ kubectl  │
│ files    │   │ install  │   │     tests/    │   │ build    │   │ apply    │
│ exist    │   │          │   │     unit/     │   │ push     │   │          │
│          │   │          │   │               │   │          │   │          │
│          │   │          │   │ 3b. Integr.   │   │          │   │          │
│          │   │          │   │     tests/    │   │          │   │          │
│          │   │          │   │     integration│   │          │   │          │
└──────────┘   └──────────┘   └───────────────┘   └──────────┘   └──────────┘
```

---

## Prerequisites

You need Python 3.8+ installed:

```bash
# Check if Python is installed
python --version
# or
python3 --version

# If not installed:
# Windows: Download from https://python.org/downloads
# Ubuntu:  sudo apt install python3 python3-pip
# Mac:     brew install python
```

---

## LAB EXERCISE 1: Run the Pipeline (Everything Passes)

### Step 1: Navigate to the lab folder

```bash
cd C:\Users\KhayumMohammed\Documents\devops\03-cicd\lab-pipeline
```

### Step 2: Install dependencies

```bash
pip install -r requirements.txt
```

### Step 3: Run the full pipeline

**On Windows CMD:**
```cmd
scripts\run-pipeline.bat
```

**On WSL/Git Bash/Linux:**
```bash
chmod +x scripts/run-pipeline.sh
./scripts/run-pipeline.sh
```

### What You Should See

```
  STAGE 1/5 - SOURCE     ✓ PASSED (all files found)
  STAGE 2/5 - BUILD      ✓ PASSED (dependencies installed)
  STAGE 3a/5 - UNIT      ✓ PASSED (30+ tests pass)
  STAGE 3b/5 - INTEG.    ✓ PASSED (API endpoints work)
  STAGE 4/5 - STAGE      ✓ PASSED (staging deployed)
  STAGE 5/5 - DEPLOY     ✓ PASSED (production deployed)

  PIPELINE PASSED SUCCESSFULLY!
```

### Step 4: Also run tests directly (to see the detailed output)

```bash
# Run just the unit tests
python -m pytest tests/unit/ -v

# Run just the integration tests
python -m pytest tests/integration/ -v

# Run ALL tests
python -m pytest -v
```

---

## LAB EXERCISE 2: Break a Unit Test (See the Pipeline Fail)

This is where the real learning happens!

### Step 1: Open `app/calculator.py` and break the add function

Change line 14 from:
```python
    return a + b
```
To:
```python
    return a - b    # BUG! Adding should not subtract!
```

### Step 2: Run the pipeline again

```cmd
scripts\run-pipeline.bat
```

### What You Should See

```
  STAGE 1/5 - SOURCE     ✓ PASSED
  STAGE 2/5 - BUILD      ✓ PASSED
  STAGE 3a/5 - UNIT TESTS:
      test_add_positive_numbers  FAILED
        assert 2 - 3 == 5   --> -1 != 5
      ...
      ✗ FAILED: Unit tests failed

  PIPELINE STOPPED at stage: TEST (Unit)
  Fix the issue and run the pipeline again.
```

### Key Observation

- The pipeline **STOPPED immediately** at the unit test stage
- Integration tests **never ran** (why waste time?)
- Staging and production deploy **never happened** (broken code blocked!)
- This is called **"fail fast"** -- the core principle of CI/CD

### Step 3: Fix it back

Change the function back to `return a + b` and run the pipeline again.
It should pass!

---

## LAB EXERCISE 3: Break an Integration Test (But Unit Tests Pass!)

This shows WHY you need BOTH unit tests AND integration tests.

### Step 1: Open `app/api.py` and break the health endpoint

Find the `do_GET` method and change the health path (around line 27):

```python
        if self.path == "/health":
```
Change to:
```python
        if self.path == "/healthz":     # WRONG PATH!
```

### Step 2: Run the pipeline

```cmd
scripts\run-pipeline.bat
```

### What You Should See

```
  STAGE 3a/5 - UNIT TESTS:     ✓ PASSED  (all 30+ pass!)
  STAGE 3b/5 - INTEGRATION TESTS:
      test_health_returns_200    FAILED
        assert 404 == 200
      ✗ FAILED: Integration tests failed

  PIPELINE STOPPED at stage: TEST (Integration)
```

### Key Observation

- Unit tests **PASSED** -- calculator.py is fine!
- Integration tests **FAILED** -- the API routing is broken!
- This is exactly why you need integration tests:
  - Unit tests check the **logic** (calculator math is correct)
  - Integration tests check the **wiring** (API paths, HTTP responses)
  - A bug in the wiring won't be caught by unit tests alone

### Step 3: Fix it back and verify

---

## LAB EXERCISE 4: Break Error Handling

### Step 1: Open `app/calculator.py` and remove the zero-check in divide

Change the divide function:
```python
def divide(a, b):
    if b == 0:
        raise ValueError("Cannot divide by zero")
    return a / b
```
To:
```python
def divide(a, b):
    # if b == 0:                              # removed the safety check!
    #     raise ValueError("Cannot divide by zero")
    return a / b
```

### Step 2: Run the pipeline

### What You Should See

```
  STAGE 3a/5 - UNIT TESTS:
      test_divide_by_zero_raises_error  FAILED
        Expected ValueError but got ZeroDivisionError
```

### Key Observation

- The test **expected** a nice `ValueError` with a clear message
- Instead it got a raw `ZeroDivisionError` (ugly crash)
- In production, this would crash your API with a 500 error
- The test caught this BEFORE it reached production!

---

## LAB EXERCISE 5: Understand Test Types

Run each test type separately and notice the difference:

### Unit Tests (fast)

```bash
python -m pytest tests/unit/ -v --tb=short
```

Notice:
- They run in **under 1 second**
- They test **functions directly** (no server needed)
- Output shows each function being tested

### Integration Tests (slower)

```bash
python -m pytest tests/integration/ -v --tb=short
```

Notice:
- They take **1-2 seconds** (starting a server takes time)
- They make **real HTTP requests**
- They test the **full stack** (HTTP -> routing -> function -> response)

### Run with detailed output

```bash
# Show print statements and detailed tracebacks
python -m pytest -v -s --tb=long

# Show test duration (which tests are slowest?)
python -m pytest -v --durations=10

# Run only tests with "error" in the name
python -m pytest -v -k "error"

# Run only tests in the TestAdd class
python -m pytest -v -k "TestAdd"
```

---

## LAB EXERCISE 6: Add Your Own Tests

### Challenge: Add a test for a new feature

1. Open `app/calculator.py` and add a new function:

```python
def power(base, exponent):
    """Raise base to the power of exponent."""
    return base ** exponent
```

2. Open `tests/unit/test_calculator.py` and add tests:

```python
from app.calculator import add, subtract, multiply, divide, percentage, average, power

class TestPower:
    def test_power_basic(self):
        assert power(2, 3) == 8

    def test_power_of_zero(self):
        assert power(5, 0) == 1

    def test_power_of_one(self):
        assert power(5, 1) == 5

    def test_power_negative_exponent(self):
        assert power(2, -1) == 0.5
```

3. Run the pipeline -- your new tests should be discovered and run!

---

## LAB EXERCISE 7: Push to GitHub (Run Real Pipeline)

If you want to see this run on real GitHub Actions:

```bash
# 1. Initialize git
cd C:\Users\KhayumMohammed\Documents\devops\03-cicd\lab-pipeline
git init
git add .
git commit -m "feat: CI/CD pipeline lab"

# 2. Create a GitHub repo (using gh CLI or GitHub web)
gh repo create cicd-lab --public --source=. --push

# 3. Go to GitHub > your repo > Actions tab
# You'll see the pipeline running!

# 4. Try pushing a broken change
# Edit calculator.py to break add()
git add .
git commit -m "break: introduce a bug"
git push

# 5. Watch the pipeline FAIL on GitHub!
# 6. Fix it and push again -- watch it PASS!
```

---

## Quick Reference: Test Commands

```bash
# Run ALL tests
python -m pytest

# Run only unit tests
python -m pytest tests/unit/

# Run only integration tests
python -m pytest tests/integration/

# Run with verbose output
python -m pytest -v

# Run a specific test file
python -m pytest tests/unit/test_calculator.py

# Run a specific test class
python -m pytest -v -k "TestDivide"

# Run a specific test function
python -m pytest -v -k "test_divide_by_zero_raises_error"

# Show slowest tests
python -m pytest --durations=5

# Stop on first failure
python -m pytest -x

# Run the full local pipeline
scripts\run-pipeline.bat          # Windows
./scripts/run-pipeline.sh         # Linux/Mac/WSL
```

---

## Key Takeaways

```
1. PIPELINE = SOURCE -> BUILD -> TEST -> STAGE -> DEPLOY

2. TESTS are the GATEKEEPER:
   - If tests fail, nothing gets deployed
   - This protects production from bugs

3. UNIT TESTS (fast, run first):
   - Test individual functions
   - Catch logic bugs
   - Run in milliseconds

4. INTEGRATION TESTS (slower, run second):
   - Test components working together
   - Catch wiring/routing bugs
   - Need running services

5. FAIL FAST:
   - Pipeline stops on first failure
   - Don't waste time on later stages
   - Developer gets immediate feedback

6. PIPELINE AS CODE:
   - Pipeline defined in YAML/script files
   - Version controlled alongside your code
   - Reproducible and auditable
```
