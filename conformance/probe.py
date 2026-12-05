"""Show what FastAPI answers an example's recorded requests (debugging aid).

usage: python3 probe.py FASTAPI_SRC example [substring of the target]
"""
import base64, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run
fa, mod = os.path.abspath(sys.argv[1]), sys.argv[2]
want = sys.argv[3] if len(sys.argv) > 3 else ""
reqs = json.load(open(os.path.join(run.HERE, "requests.json")))[mod]
pa = run.free_port()
a = run.serve_fastapi(fa, mod, pa)
try:
    run.wait_port(pa, a)
    for r in reqs:
        if want and want not in r["target"]:
            continue
        res = run.send(pa, r)
        print(r["method"], r["target"], r["headers"], base64.b64decode(r["body"])[:80])
        print("   ", res["status"], res["headers"], res["body"][:500])
finally:
    a.terminate()
