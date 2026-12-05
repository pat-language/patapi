#!/bin/bash
# The FastAPI side of the test bed: FastAPI at the pinned commit with its
# test dependencies (uv), and the request corpus recorded from its own
# tutorial tests (requests.json). Then `python3 run.py .fastapi` compares.
# usage: conformance/setup.sh [--record]
set -e
cd "$(dirname "$0")"
COMMIT=$(sed -E 's/.*\(([0-9a-f]+)\).*/\1/' FASTAPI_VERSION)
if [ ! -d .fastapi ]; then
    git clone -q https://github.com/fastapi/fastapi.git .fastapi
fi
git -C .fastapi fetch -q origin "$COMMIT" 2>/dev/null || true
git -C .fastapi checkout -q "$COMMIT"
(cd .fastapi && uv sync -q --python 3.13 --group tests --extra all)
if [ "$1" = "--record" ]; then
    (cd .fastapi && RECORD_OUT="$PWD/../requests.json" PYTHONPATH="$PWD/.." .venv/bin/python -m pytest -q -p record_plugin tests/test_tutorial >/dev/null || true)
    python3 classify.py .fastapi examples.json requests.json labels.json
fi
echo "ready: python3 conformance/run.py conformance/.fastapi"
