# =============================================================================
#  Dockerfile - Container for the Calculator API
# =============================================================================
#
#  In a real CI/CD pipeline, the BUILD stage creates this Docker image
#  and the DEPLOY stage pushes it to a registry and deploys it.
#
#  Build:  docker build -t calculator-api .
#  Run:    docker run -p 8080:8080 calculator-api
#  Test:   curl http://localhost:8080/health
#
# =============================================================================

FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy dependency file first (for Docker layer caching)
COPY requirements.txt .

# Install dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app/ ./app/

# Expose port
EXPOSE 8080

# Health check (Docker will monitor this)
HEALTHCHECK --interval=30s --timeout=5s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health')" || exit 1

# Run the API
CMD ["python", "-m", "app.api"]
