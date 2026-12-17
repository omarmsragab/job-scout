#!/bin/bash
# One-time setup: creates the Python environment and checks for Claude Code.
#   ./setup.sh
cd "$(dirname "$0")"

if [ ! -f settings.yaml ]; then
  cp settings.example.yaml settings.yaml || exit 1
  echo "Created settings.yaml from settings.example.yaml."
fi

# The newest Python 3.11+ on this machine.
PY=""
for v in python3.14 python3.13 python3.12 python3.11 python3; do
  if command -v "$v" >/dev/null && "$v" -c 'import sys; sys.exit(sys.version_info < (3, 11))'; then
    PY="$v"; break
  fi
done
if [ -z "$PY" ]; then
  echo "Python 3.11 or newer is needed. Install it from https://www.python.org/downloads/ and run ./setup.sh again."
  exit 1
fi
echo "Using $($PY --version)"

[ -d .venv ] || "$PY" -m venv .venv || exit 1
.venv/bin/python -m pip install --quiet --upgrade pip
.venv/bin/python -m pip install --quiet -r requirements.txt || exit 1
mkdir -p logs resumes cover_letters
echo "Python packages installed."

echo "Running the tests..."
.venv/bin/python -m pytest -q -p no:cacheprovider | tail -1

if command -v claude >/dev/null || [ -x ~/.local/bin/claude ] || [ -x ~/.claude/local/claude ] \
    || ls ~/.vscode/extensions/anthropic.claude-code-* >/dev/null 2>&1; then
  echo "Claude Code found."
else
  echo
  echo "Claude Code isn't installed yet. Job scoring and cover letters need it:"
  echo "  curl -fsSL https://claude.ai/install.sh | bash"
  echo "then run 'claude' once and log in with your Claude account."
fi

echo
echo "Setup done. Start the app with ./serve.sh and open http://localhost:8000"
