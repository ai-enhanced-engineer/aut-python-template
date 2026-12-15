# Project task runner
# Run `just` or `just --list` to see available recipes

set dotenv-load := false
set shell := ["bash", "-cu"]

# Every uv command fails on a stale uv.lock instead of rewriting it (run `uv lock` on purpose)
export UV_LOCKED := "1"

# Configuration
python_version := "3.12"
source_dir := "src/"
test_dir := "tests/"


# Display available recipes
default:
    @just --list

# ----------------------------
# Environment Management
# ----------------------------

# Set up Python version, venv, and install dependencies
init:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "🔧 Installing uv if missing..."
    if ! command -v uv >/dev/null 2>&1; then
        echo "📦 Installing uv..."
        python3 -m pip install --user --upgrade uv
    else
        echo "✅ uv is already installed"
    fi
    echo "🐍 Setting up Python {{ python_version }} environment..."
    uv python install {{ python_version }}
    uv venv --allow-existing --python {{ python_version }} .venv
    echo "📦 Installing project dependencies..."
    # Re-lock first: a project renamed after cloning the template no longer matches uv.lock
    env -u UV_LOCKED uv lock
    uv sync --locked --extra dev
    echo "🔗 Setting up pre-commit hooks..."
    if [ -f .pre-commit-config.yaml ]; then
        uv run pre-commit install
        echo "✅ Pre-commit hooks installed"
    else
        echo "⚠️  No .pre-commit-config.yaml found, skipping pre-commit setup"
    fi
    echo "🎉 Environment setup complete!"

# Sync dependencies from uv.lock; fails if the lock no longer matches pyproject.toml (run `uv lock`)
sync:
    @echo "Syncing project dependencies..."
    uv sync --locked --extra dev
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Clean Python caches and tooling artifacts
clean-project:
    @echo "Cleaning project caches..."
    find . -type d \( -name '.pytest_cache' -o -name '.ruff_cache' -o -name '.mypy_cache' -o -name '__pycache__' \) -exec rm -rf {} +
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Remove the virtual environment folder
clean-env:
    @echo "Deleting virtual environment..."
    rm -rf .venv
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# ----------------------------
# Code Quality
# ----------------------------

# Check formatting with ruff (fails on unformatted files; `just fix` rewrites them)
format:
    @echo "Checking formatting with ruff..."
    uv run ruff format --check
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Lint with ruff (fails on any finding; `just fix` applies the safe fixes)
lint:
    @echo "Running lint checks with ruff..."
    uv run ruff check . --no-fix
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Rewrite formatting and apply ruff's safe lint fixes
fix:
    @echo "Formatting and fixing with ruff..."
    uv run ruff format
    uv run ruff check . --fix
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Perform static type checks using mypy
type-check:
    @echo "Running type checks with mypy..."
    uv run --extra dev mypy {{ source_dir }}
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# ----------------------------
# Tests
# ----------------------------

# Run unit tests with pytest
test-unit:
    @echo "Running UNIT tests with pytest..."
    uv run python -m pytest -vv --verbose -s {{ test_dir }}
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Run functional tests with pytest
test-functional:
    @echo "Running FUNCTIONAL tests with pytest..."
    uv run python -m pytest -m functional -vv --verbose -s {{ test_dir }}
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Run integration tests with pytest
test-integration:
    @echo "Running INTEGRATION tests with pytest..."
    uv run python -m pytest -m integration -vv --verbose -s {{ test_dir }}
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Run standard tests with coverage report (excludes integration)
test:
    @echo "Running tests with pytest..."
    uv run python -m pytest -m "not integration" -vv -s {{ test_dir }} \
        --cov=src \
        --cov-config=pyproject.toml \
        --cov-fail-under=80 \
        --cov-report=term-missing
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# Run all tests including integration tests
test-all:
    @echo "Running ALL tests with pytest..."
    uv run python -m pytest -vv -s {{ test_dir }} \
        --cov=src \
        --cov-config=pyproject.toml \
        --cov-fail-under=80 \
        --cov-report=term-missing
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# ----------------------------
# Branch Validation
# ----------------------------

# Run formatting, linting, type checks, and tests
validate-branch: format lint type-check test
    @echo "🎉 Branch validation successful - ready for PR!"
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'

# ----------------------------
# Run Application
# ----------------------------

# Run the main application module
run:
    @echo "🚀 Running main application..."
    uv run python -m src.main
    @printf '\033[0;32m--------------------------------------------------\033[0m\n'
