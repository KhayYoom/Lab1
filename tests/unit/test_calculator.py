"""
=============================================================================
UNIT TESTS - test_calculator.py
=============================================================================

WHAT ARE UNIT TESTS?
  Unit tests check INDIVIDUAL FUNCTIONS in isolation.
  They are the FASTEST tests in the pipeline.
  They don't need a running server, database, or network.

  In a CI/CD pipeline, unit tests run FIRST because:
    - They are fast (milliseconds each)
    - They catch most bugs
    - Quick feedback for developers

HOW THIS FILE WORKS:
  - Each function starting with "test_" is a TEST CASE
  - pytest discovers and runs all test_ functions automatically
  - If any assert fails, the test FAILS and the pipeline STOPS

HOW TO RUN:
  pytest tests/unit/test_calculator.py -v

EXPERIMENT:
  1. Run tests (they should all pass)
  2. Break a function in calculator.py (e.g., change + to -)
  3. Run tests again -- watch them FAIL
  4. Fix the function -- watch them PASS again
  This is exactly what happens in a CI/CD pipeline on every commit!
=============================================================================
"""

import pytest
from app.calculator import add, subtract, multiply, divide, percentage, average


# ===========================================================================
# TEST GROUP 1: Addition
# ===========================================================================

class TestAdd:
    """Tests for the add() function."""

    def test_add_positive_numbers(self):
        """Two positive numbers should add correctly."""
        result = add(2, 3)
        assert result == 5, f"Expected 5, got {result}"

    def test_add_negative_numbers(self):
        """Two negative numbers should add correctly."""
        assert add(-1, -1) == -2

    def test_add_positive_and_negative(self):
        """A positive and negative number should add correctly."""
        assert add(10, -3) == 7

    def test_add_zero(self):
        """Adding zero should return the other number."""
        assert add(5, 0) == 5
        assert add(0, 5) == 5

    def test_add_floats(self):
        """Floating point addition should work."""
        result = add(0.1, 0.2)
        assert abs(result - 0.3) < 0.0001  # float comparison needs tolerance


# ===========================================================================
# TEST GROUP 2: Subtraction
# ===========================================================================

class TestSubtract:
    """Tests for the subtract() function."""

    def test_subtract_basic(self):
        assert subtract(10, 3) == 7

    def test_subtract_resulting_negative(self):
        """Subtracting a larger number gives negative result."""
        assert subtract(3, 10) == -7

    def test_subtract_zero(self):
        assert subtract(5, 0) == 5


# ===========================================================================
# TEST GROUP 3: Multiplication
# ===========================================================================

class TestMultiply:
    """Tests for the multiply() function."""

    def test_multiply_basic(self):
        assert multiply(3, 4) == 12

    def test_multiply_by_zero(self):
        """Anything times zero is zero."""
        assert multiply(100, 0) == 0

    def test_multiply_negative(self):
        """Negative times negative is positive."""
        assert multiply(-3, -4) == 12

    def test_multiply_mixed_signs(self):
        """Positive times negative is negative."""
        assert multiply(3, -4) == -12


# ===========================================================================
# TEST GROUP 4: Division
# ===========================================================================

class TestDivide:
    """Tests for the divide() function."""

    def test_divide_basic(self):
        assert divide(10, 2) == 5.0

    def test_divide_with_remainder(self):
        result = divide(10, 3)
        assert abs(result - 3.3333) < 0.001

    def test_divide_by_zero_raises_error(self):
        """
        THIS IS AN IMPORTANT TEST PATTERN:
        We test that ERRORS are raised correctly.
        In CI/CD, we want to make sure error handling works!
        """
        with pytest.raises(ValueError, match="Cannot divide by zero"):
            divide(10, 0)

    def test_divide_negative(self):
        assert divide(-10, 2) == -5.0


# ===========================================================================
# TEST GROUP 5: Percentage
# ===========================================================================

class TestPercentage:
    """Tests for the percentage() function."""

    def test_percentage_basic(self):
        """50 out of 200 should be 25%."""
        assert percentage(50, 200) == 25.0

    def test_percentage_full(self):
        """100 out of 100 should be 100%."""
        assert percentage(100, 100) == 100.0

    def test_percentage_zero_total_raises_error(self):
        with pytest.raises(ValueError, match="Total cannot be zero"):
            percentage(50, 0)


# ===========================================================================
# TEST GROUP 6: Average
# ===========================================================================

class TestAverage:
    """Tests for the average() function."""

    def test_average_basic(self):
        assert average([10, 20, 30]) == 20.0

    def test_average_single_value(self):
        assert average([42]) == 42.0

    def test_average_with_negatives(self):
        assert average([-10, 10]) == 0.0

    def test_average_empty_list_raises_error(self):
        with pytest.raises(ValueError, match="Cannot calculate average of empty list"):
            average([])


# ===========================================================================
# BONUS: PARAMETERIZED TESTS
# ===========================================================================

class TestParameterized:
    """
    Parameterized tests run the SAME test with DIFFERENT inputs.
    This is powerful for testing many cases without writing many functions.
    """

    @pytest.mark.parametrize("a, b, expected", [
        (1, 1, 2),
        (0, 0, 0),
        (-1, 1, 0),
        (100, 200, 300),
        (999, 1, 1000),
    ])
    def test_add_many_cases(self, a, b, expected):
        """Test add() with many different inputs."""
        assert add(a, b) == expected

    @pytest.mark.parametrize("a, b, expected", [
        (10, 2, 5.0),
        (9, 3, 3.0),
        (100, 4, 25.0),
        (1, 1, 1.0),
    ])
    def test_divide_many_cases(self, a, b, expected):
        """Test divide() with many different inputs."""
        assert divide(a, b) == expected
