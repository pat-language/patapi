"""Print FastAPI's /openapi.json for examples (debugging aid).

usage: python3 fadump.py FASTAPI_SRC example...
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run
fa = os.path.abspath(sys.argv[1])
for mod in sys.argv[2:]:
    pa = run.free_port()
    a = run.serve_fastapi(fa, mod, pa)
    try:
        run.wait_port(pa, a)
        r = run.send(pa, {"method": "GET", "target": "/openapi.json", "headers": [], "body": ""})
        print("=====", mod)
        print(json.dumps(json.loads(r["body"]), indent=1))
    finally:
        a.terminate()
