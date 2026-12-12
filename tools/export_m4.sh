#!/usr/bin/env bash
# One-command Milestone 4 check: data contract, then the headless Godot suite.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="${HOME}/.local/bin:${PATH}"
python3 tools/validate_data.py
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
