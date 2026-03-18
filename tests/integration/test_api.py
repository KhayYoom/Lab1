"""
=============================================================================
INTEGRATION TESTS - test_api.py
=============================================================================

WHAT ARE INTEGRATION TESTS?
  Integration tests check that MULTIPLE COMPONENTS work TOGETHER.
  Here we test the API endpoints, which means:
    - The HTTP server must be running
    - The request must be parsed correctly
    - The calculator functions must be called
    - The response must be formatted correctly

  Integration tests are SLOWER than unit tests because they:
    - Start a real server
    - Make real HTTP requests
    - Test the full request/response cycle

IN THE CI/CD PIPELINE:
  Unit tests run FIRST (fast, catch most bugs)
  Integration tests run SECOND (slower, catch wiring issues)
  If unit tests fail, integration tests DON'T RUN (fail fast!)

HOW TO RUN:
  pytest tests/integration/test_api.py -v

EXPERIMENT:
  1. Break the API routing (change a path in api.py)
  2. Unit tests still pass! (they test calculator.py directly)
  3. Integration tests FAIL! (they test the full API)
  This shows WHY you need BOTH types of tests!
=============================================================================
"""

import json
import threading
import time
import urllib.request
import urllib.error
import pytest
from app.api import create_server


# ===========================================================================
# TEST FIXTURE: Start/stop the server for each test
# ===========================================================================

@pytest.fixture(scope="module")
def api_server():
    """
    WHAT IS A FIXTURE?
    A fixture sets up resources needed for tests.
    This one starts the API server before tests run,
    and stops it after all tests in this file are done.

    scope="module" means: start ONCE for all tests in this file
    (not once per test -- that would be slow!)
    """
    port = 9999  # use a different port to avoid conflicts
    server = create_server(port)

    # Run server in a background thread
    thread = threading.Thread(target=server.serve_forever)
    thread.daemon = True  # thread dies when main program exits
    thread.start()

    # Wait for server to be ready
    time.sleep(0.5)

    yield f"http://127.0.0.1:{port}"  # provide the base URL to tests

    # Cleanup: stop the server
    server.shutdown()


def make_request(url, method="GET", data=None):
    """Helper function to make HTTP requests."""
    if data:
        body = json.dumps(data).encode("utf-8")
        req = urllib.request.Request(
            url, data=body, method=method,
            headers={"Content-Type": "application/json"}
        )
    else:
        req = urllib.request.Request(url, method=method)

    try:
        with urllib.request.urlopen(req) as response:
            return {
                "status": response.status,
                "body": json.loads(response.read().decode())
            }
    except urllib.error.HTTPError as e:
        return {
            "status": e.code,
            "body": json.loads(e.read().decode())
        }


# ===========================================================================
# TEST GROUP 1: Health Check Endpoint
# ===========================================================================

class TestHealthEndpoint:
    """
    Health checks are CRITICAL in CI/CD pipelines.
    After deploying, the pipeline calls /health to verify the app is alive.
    If /health fails, the deployment is rolled back!
    """

    def test_health_returns_200(self, api_server):
        """Health endpoint should return 200 OK."""
        result = make_request(f"{api_server}/health")
        assert result["status"] == 200

    def test_health_returns_correct_body(self, api_server):
        """Health endpoint should include status and version."""
        result = make_request(f"{api_server}/health")
        body = result["body"]

        assert body["status"] == "healthy"
        assert body["service"] == "calculator-api"
        assert "version" in body


# ===========================================================================
# TEST GROUP 2: Root Endpoint
# ===========================================================================

class TestRootEndpoint:

    def test_root_returns_200(self, api_server):
        result = make_request(f"{api_server}/")
        assert result["status"] == 200

    def test_root_lists_endpoints(self, api_server):
        result = make_request(f"{api_server}/")
        assert "endpoints" in result["body"]


# ===========================================================================
# TEST GROUP 3: Calculate Endpoint (the main functionality)
# ===========================================================================

class TestCalculateEndpoint:
    """Tests for POST /calculate -- the core API functionality."""

    def test_add_via_api(self, api_server):
        """Test addition through the full API stack."""
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "add", "a": 10, "b": 5}
        )
        assert result["status"] == 200
        assert result["body"]["result"] == 15
        assert result["body"]["operation"] == "add"

    def test_subtract_via_api(self, api_server):
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "subtract", "a": 10, "b": 3}
        )
        assert result["status"] == 200
        assert result["body"]["result"] == 7

    def test_multiply_via_api(self, api_server):
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "multiply", "a": 4, "b": 5}
        )
        assert result["status"] == 200
        assert result["body"]["result"] == 20

    def test_divide_via_api(self, api_server):
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "divide", "a": 20, "b": 4}
        )
        assert result["status"] == 200
        assert result["body"]["result"] == 5.0

    def test_average_via_api(self, api_server):
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "average", "numbers": [10, 20, 30]}
        )
        assert result["status"] == 200
        assert result["body"]["result"] == 20.0


# ===========================================================================
# TEST GROUP 4: Error Handling
# ===========================================================================

class TestErrorHandling:
    """
    Testing error cases is just as important as testing success cases.
    In production, bad requests WILL happen. The API must handle them
    gracefully, not crash.
    """

    def test_divide_by_zero_returns_400(self, api_server):
        """API should return 400 (Bad Request), not 500 (Server Error)."""
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "divide", "a": 10, "b": 0}
        )
        assert result["status"] == 400
        assert "Cannot divide by zero" in result["body"]["error"]

    def test_unknown_operation_returns_400(self, api_server):
        result = make_request(
            f"{api_server}/calculate",
            method="POST",
            data={"operation": "power", "a": 2, "b": 3}
        )
        assert result["status"] == 400
        assert "Unknown operation" in result["body"]["error"]

    def test_not_found_returns_404(self, api_server):
        """Requesting a non-existent endpoint should return 404."""
        result = make_request(f"{api_server}/nonexistent")
        assert result["status"] == 404

    def test_invalid_json_returns_400(self, api_server):
        """Sending garbage data should not crash the server."""
        req = urllib.request.Request(
            f"{api_server}/calculate",
            data=b"this is not json",
            method="POST",
            headers={"Content-Type": "application/json"}
        )
        try:
            with urllib.request.urlopen(req) as response:
                status = response.status
        except urllib.error.HTTPError as e:
            status = e.code

        assert status == 400  # Bad request, NOT 500 server error
