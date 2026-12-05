"""Print an example's /openapi.json from FastAPI and from its port, normalized (debugging aid).

usage: python3 dump.py FASTAPI_SRC example [path]
"""
import json, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run
fa, mod = os.path.abspath(sys.argv[1]), sys.argv[2]
path = sys.argv[3] if len(sys.argv) > 3 else "/openapi.json"
pa, pb = run.free_port(), run.free_port()
a, b = run.serve_fastapi(fa, mod, pa), run.serve_port(mod, pb)
try:
    run.wait_port(pa, a); run.wait_port(pb, b)
    req = {"method": "GET", "target": path, "headers": [], "body": ""}
    for name, p in (("fastapi", pa), ("patapi", pb)):
        r = run.send(p, req)
        print("=====", name, r["status"], r["headers"])
        try:
            print(json.dumps(run.normalize(json.loads(r["body"])), indent=1))
        except ValueError:
            print(r["body"][:2000])
finally:
    a.terminate(); b.terminate()
