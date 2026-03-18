"""
calculator.py - A simple calculator module.

This is the CORE APPLICATION code that the pipeline will:
  1. BUILD   (install dependencies)
  2. TEST    (run unit + integration tests against this code)
  3. STAGE   (preview)
  4. DEPLOY  (ship to production)

Try breaking these functions to see how tests catch bugs!
"""


def add(a, b):
    """Add two numbers together."""
    return a + b


def subtract(a, b):
    """Subtract b from a."""
    return a - b


def multiply(a, b):
    """Multiply two numbers."""
    return a * b


def divide(a, b):
    """
    Divide a by b.
    Raises ValueError if b is zero.
    """
    if b == 0:
        raise ValueError("Cannot divide by zero")
    return a / b


def percentage(value, total):
    """Calculate what percentage 'value' is of 'total'."""
    if total == 0:
        raise ValueError("Total cannot be zero")
    return (value / total) * 100


def average(numbers):
    """Calculate the average of a list of numbers."""
    if not numbers:
        raise ValueError("Cannot calculate average of empty list")
    return sum(numbers) / len(numbers)
