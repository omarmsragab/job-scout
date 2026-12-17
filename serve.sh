#!/bin/bash
# Starts the job browser at http://localhost:8000
cd "$(dirname "$0")"
exec .venv/bin/python -m uvicorn jobscout.web.app:app --host 127.0.0.1 --port "${PORT:-8000}"
