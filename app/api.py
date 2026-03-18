"""
api.py - A simple REST API that uses the calculator module.

This represents a real-world web service.
Integration tests will test the API endpoints.
Unit tests will test the calculator functions directly.
"""

from http.server import HTTPServer, BaseHTTPRequestHandler
import json
from app.calculator import add, subtract, multiply, divide, percentage, average


class CalculatorHandler(BaseHTTPRequestHandler):
    """HTTP request handler for the Calculator API."""

    def _send_response(self, status_code, data):
        """Send a JSON response."""
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(data).encode())

    def do_GET(self):
        """Handle GET requests."""
        if self.path == "/health":
            self._send_response(200, {
                "status": "healthy",
                "service": "calculator-api",
                "version": "1.0.0"
            })
        elif self.path == "/":
            self._send_response(200, {
                "message": "Calculator API",
                "endpoints": [
                    "GET  /health",
                    "POST /calculate"
                ]
            })
        else:
            self._send_response(404, {"error": "Not found"})

    def do_POST(self):
        """Handle POST requests."""
        if self.path == "/calculate":
            try:
                content_length = int(self.headers.get("Content-Length", 0))
                body = self.rfile.read(content_length)
                data = json.loads(body)

                operation = data.get("operation")
                a = data.get("a")
                b = data.get("b")
                numbers = data.get("numbers")

                if operation == "add":
                    result = add(a, b)
                elif operation == "subtract":
                    result = subtract(a, b)
                elif operation == "multiply":
                    result = multiply(a, b)
                elif operation == "divide":
                    result = divide(a, b)
                elif operation == "percentage":
                    result = percentage(a, b)
                elif operation == "average":
                    result = average(numbers)
                else:
                    self._send_response(400, {
                        "error": f"Unknown operation: {operation}"
                    })
                    return

                self._send_response(200, {
                    "operation": operation,
                    "result": result
                })

            except ValueError as e:
                self._send_response(400, {"error": str(e)})
            except (json.JSONDecodeError, TypeError) as e:
                self._send_response(400, {"error": f"Invalid request: {e}"})
        else:
            self._send_response(404, {"error": "Not found"})

    def log_message(self, format, *args):
        """Suppress default logging (cleaner test output)."""
        pass


def create_server(port=8080):
    """Create and return an HTTP server instance."""
    server = HTTPServer(("127.0.0.1", port), CalculatorHandler)
    return server


if __name__ == "__main__":
    port = 8080
    server = create_server(port)
    print(f"Calculator API running on http://127.0.0.1:{port}")
    print("Press Ctrl+C to stop")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nServer stopped.")
        server.server_close()
