"""Replay FastAPI's tutorial request corpus against the original apps
(uvicorn) and their patapi ports, and write the scoreboard.

usage: python3 run.py FASTAPI_SRC [example ...]
  FASTAPI_SRC: the FastAPI checkout setup.sh made (its .venv runs uvicorn)
  example: only these (module names, `body.tutorial001`); default all
"""
import http.client, json, os, socket, subprocess, sys, time, base64, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
# the features of labels.json patapi has now: not listed as missing
SUPPORTED = {"constraints", "dependencies", "param metadata", "several body parameters / Body(embed)", "jsonable_encoder", "operation config", "rich types", "response_model", "response classes", "exception handlers", "model params", "parameter models (a class of cookies or headers)", "pydantic extras", "forms/files", "background tasks", "middleware", "routers", "static files", "security", "lifespan/events", "database", "yield dependencies that see the handler's errors (pat has no generators)", "validators (AfterValidator)"}
SIGNIFICANT = {"content-type", "location", "allow", "set-cookie", "www-authenticate"}
NORMALIZED_KEYS = {"description"}


def free_port():
    s = socket.socket()
    s.bind(("127.0.0.1", 0))
    p = s.getsockname()[1]
    s.close()
    return p


def wait_port(port, proc, timeout=20.0):
    end = time.time() + timeout
    while time.time() < end:
        if proc.poll() is not None:
            return False
        try:
            socket.create_connection(("127.0.0.1", port), 0.2).close()
            return True
        except OSError:
            time.sleep(0.05)
    return False


def send(port, r):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    body = base64.b64decode(r["body"])
    headers = {k: v for k, v in r["headers"]}
    if body or r["method"] in ("POST", "PUT", "PATCH"):
        headers.setdefault("content-length", str(len(body)))
    try:
        c.putrequest(r["method"], r["target"], skip_accept_encoding=True)
        for k, v in r["headers"]:
            c.putheader(k, v)
        if "content-length" not in {k.lower() for k, _ in r["headers"]} and (body or r["method"] in ("POST", "PUT", "PATCH")):
            c.putheader("content-length", str(len(body)))
        c.endheaders(body if body else None)
        res = c.getresponse()
        data = res.read()
        hdrs = {}
        for k, v in res.getheaders():
            k = k.lower()
            # the server's own address, which differs between the two
            v = v.replace(f"http://127.0.0.1:{port}", "http://testserver").replace(f"127.0.0.1:{port}", "testserver")
            if k in SIGNIFICANT or k.startswith("x-") or k.startswith("access-control-"):
                hdrs.setdefault(k, []).append(v)
        # the server's own address in a body (an echoed Host header)
        data = data.replace(f"127.0.0.1:{port}".encode(), b"testserver")
        return {"status": res.status, "headers": hdrs, "body": data}
    except Exception as e:
        return {"status": -1, "headers": {}, "body": repr(e).encode()}
    finally:
        c.close()


def normalize(v):
    if isinstance(v, dict):
        return {k: normalize(x) for k, x in sorted(v.items()) if k not in NORMALIZED_KEYS}
    if isinstance(v, list):
        return [normalize(x) for x in v]
    return v


def body_value(resp, openapi):
    ct = ",".join(resp["headers"].get("content-type", []))
    if "json" in ct:
        try:
            v = json.loads(resp["body"])
            return normalize(v) if openapi else v
        except ValueError:
            pass
    return resp["body"].decode("utf-8", "replace")


def tree_diff(x, y, path, out):
    """The paths where two JSON values differ (an OpenAPI document's)."""
    if type(x) is not type(y):
        out.append(f"openapi {path}: {json.dumps(x)[:120]} vs {json.dumps(y)[:120]}")
    elif isinstance(x, dict):
        for k in sorted(set(x) | set(y)):
            if k not in x:
                out.append(f"openapi {path}/{k}: only patapi {json.dumps(y[k])[:100]}")
            elif k not in y:
                out.append(f"openapi {path}/{k}: only fastapi {json.dumps(x[k])[:100]}")
            else:
                tree_diff(x[k], y[k], f"{path}/{k}", out)
    elif isinstance(x, list):
        if len(x) != len(y):
            out.append(f"openapi {path}: {json.dumps(x)[:120]} vs {json.dumps(y)[:120]}")
        else:
            for i, (p, q) in enumerate(zip(x, y)):
                tree_diff(p, q, f"{path}[{i}]", out)
    elif x != y:
        out.append(f"openapi {path}: {json.dumps(x)[:100]} vs {json.dumps(y)[:100]}")


def set_members(doc):
    """The names of the object members that are Python sets: the
    properties an OpenAPI document marks `uniqueItems`."""
    out = set()
    def walk(v):
        if isinstance(v, dict):
            for k, x in (v.get("properties") or {}).items():
                if isinstance(x, dict) and (x.get("uniqueItems") or any(isinstance(y, dict) and y.get("uniqueItems") for y in x.get("anyOf", []))):
                    out.add(k)
            for x in v.values():
                walk(x)
        elif isinstance(v, list):
            for x in v:
                walk(x)
    walk(doc)
    return out


def jwt_claims(s):
    """A JWT's header and claims, or None for another string."""
    parts = s.split(".") if isinstance(s, str) else []
    if len(parts) != 3:
        return None
    try:
        dec = lambda p: json.loads(base64.urlsafe_b64decode(p + "=" * (-len(p) % 4)))
        return dec(parts[0]), dec(parts[1])
    except Exception:
        return None


def same_token(a, b):
    """Whether two JWTs say the same, their time claims (exp, iat, nbf)
    within 5 seconds: each server stamps its own clock."""
    ca, cb = jwt_claims(a), jwt_claims(b)
    if ca is None or cb is None or ca[0] != cb[0]:
        return False
    ka, kb = dict(ca[1]), dict(cb[1])
    for k in ("exp", "iat", "nbf"):
        x, y = ka.pop(k, None), kb.pop(k, None)
        if (x is None) != (y is None) or x is not None and abs(x - y) > 5:
            return False
    return ka == kb


def tokens_aligned(va, vb):
    """b with each JWT that says what a's says replaced by a's."""
    if isinstance(va, dict) and isinstance(vb, dict):
        return {k: tokens_aligned(va.get(k), x) if k in va else x for k, x in vb.items()}
    if isinstance(va, list) and isinstance(vb, list) and len(va) == len(vb):
        return [tokens_aligned(x, y) for x, y in zip(va, vb)]
    if isinstance(va, str) and isinstance(vb, str) and va != vb and same_token(va, vb):
        return va
    return vb


def unordered(v, names):
    """A JSON value with the arrays under the given member names sorted
    (a Python set's order is its hash's, random per process)."""
    if isinstance(v, dict):
        return {k: (sorted((unordered(y, names) for y in x), key=json.dumps) if k in names and isinstance(x, list) else unordered(x, names)) for k, x in v.items()}
    if isinstance(v, list):
        return [unordered(x, names) for x in v]
    return v


def keys_only(r):
    """A response whose JSON body is an object, the body reduced to its
    member names (a random answer: its form)."""
    try:
        v = json.loads(r["body"])
    except ValueError:
        return r
    if not isinstance(v, dict):
        return r
    return dict(r, body=json.dumps(sorted(v)).encode(), headers={k: x for k, x in r["headers"].items() if k != "content-length"})


def numeric(v):
    """Whether a header value is a decimal number."""
    try:
        float(v)
        return True
    except ValueError:
        return False


def compare(a, b, openapi, sets=frozenset()):
    diffs = []
    if a["status"] != b["status"]:
        diffs.append(f"status {a['status']} vs {b['status']}")
    for k in sorted(set(a["headers"]) | set(b["headers"])):
        if k.startswith("x-") and all(numeric(v) for v in (a["headers"].get(k) or []) + (b["headers"].get(k) or [])) and a["headers"].get(k) and b["headers"].get(k):
            # a measurement (a process time): compared by form
            continue
        if a["headers"].get(k) != b["headers"].get(k):
            diffs.append(f"header {k}: {a['headers'].get(k)} vs {b['headers'].get(k)}")
    va, vb = body_value(a, openapi), body_value(b, openapi)
    if sets and not openapi:
        va, vb = unordered(va, sets), unordered(vb, sets)
    if not openapi:
        vb = tokens_aligned(va, vb)
    if openapi and isinstance(va, dict) and isinstance(vb, dict):
        tree_diff(va, vb, "", diffs)
    elif va != vb:
        sa, sb = json.dumps(va)[:300], json.dumps(vb)[:300]
        diffs.append(f"body {sa} vs {sb}")
    return diffs


def port_module(mod):
    return mod.replace(".", "__")


def build_ports():
    """Write the dispatcher over ports/src/*.pat and build it (release)."""
    src = os.path.join(HERE, "ports", "src")
    mods = sorted(f[:-4] for f in os.listdir(src) if f.endswith(".pat") and f != "main.pat")
    lines = ['"""The conformance ports: `ports <example> <port>` serves one."""', "", "from std.args import argv"]
    for m in mods:
        lines.append(f"import {m}")
    lines += ["", "def main() throws IoError, ValueError:", '    """Serve the example named by the first argument on the port the second gives."""',
              "    var a = argv()", "    var name = a[0]", "    var port = int(a[1])"]
    for m in mods:
        lines.append(f'    if name == "{m}":')
        lines.append(f'        {m}.make_app().run("127.0.0.1", port)')
        lines.append("        return")
    lines.append('    eprint("no port " + name)')
    open(os.path.join(src, "main.pat"), "w").write("\n".join(lines) + "\n")
    pat = os.environ.get("PAT", "pat")
    r = subprocess.run([pat, "build", "--release"], cwd=os.path.join(HERE, "ports"), capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("ports build failed:\n" + r.stdout + r.stderr)
    return set(m.replace("__", ".") for m in mods)


def serve_fastapi(fa, mod, port):
    py = os.path.join(fa, ".venv", "bin", "python")
    return subprocess.Popen([py, "-m", "uvicorn", f"docs_src.{mod}:app", "--port", str(port), "--log-level", "error"],
                            cwd=fa, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def serve_port(mod, port, cwd=None):
    exe = os.path.join(HERE, "ports", "target", "release", "ports")
    return subprocess.Popen([exe, port_module(mod), str(port)], stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, cwd=cwd)


# the files an example's FastAPI test creates in its working directory
# first (written for both servers)
SETUP = {
    "static_files.tutorial001": {"static/sample.txt": "This is a sample static file."},
}
# the files an example's server writes, removed before it starts (each
# server begins with an empty database)
FRESH = ["database.db"]

# requests whose answer is random (`random.choice`): compared by status
# and the body's member names
RANDOM = {("query_params_str_validations.tutorial015", "GET /items")}


def run_example(fa, mod, reqs):
    pa, pb = free_port(), free_port()
    # the port in a directory of its own: the servers' files apart
    port_dir = tempfile.mkdtemp(prefix="patapi_port_")
    for d in (fa, port_dir):
        for rel, text in SETUP.get(mod, {}).items():
            os.makedirs(os.path.dirname(os.path.join(d, rel)), exist_ok=True)
            open(os.path.join(d, rel), "w").write(text)
        for rel in FRESH:
            if os.path.exists(os.path.join(d, rel)):
                os.remove(os.path.join(d, rel))
    a, b = serve_fastapi(fa, mod, pa), serve_port(mod, pb, port_dir)
    try:
        if not wait_port(pa, a):
            return {"error": "the FastAPI app did not start"}
        if not wait_port(pb, b):
            err = b.stderr.read() if b.poll() is not None else ""
            return {"error": "the port did not start: " + " ".join(err.split())[:300]}
        out = []
        doc = send(pa, {"method": "GET", "target": "/openapi.json", "headers": [], "body": ""})
        try:
            sets = set_members(json.loads(doc["body"]))
        except ValueError:
            sets = set()
        for r in reqs:
            openapi = r["target"].split("?")[0] == "/openapi.json"
            ra, rb = send(pa, r), send(pb, r)
            req = f"{r['method']} {r['target']}"
            if (mod, req) in RANDOM:
                ra, rb = keys_only(ra), keys_only(rb)
            out.append({"request": req, "openapi": openapi, "diffs": compare(ra, rb, openapi, sets)})
        return {"requests": out}
    finally:
        for p in (a, b):
            p.terminate()
            try:
                p.wait(5)
            except subprocess.TimeoutExpired:
                p.kill()


def main():
    fa = os.path.abspath(sys.argv[1])
    only = set(sys.argv[2:])
    examples = json.load(open(os.path.join(HERE, "examples.json")))
    corpus = json.load(open(os.path.join(HERE, "requests.json")))
    labels = json.load(open(os.path.join(HERE, "labels.json")))
    overrides = json.load(open(os.path.join(HERE, "overrides.json")))
    ported = build_ports()
    results = {}
    for chap, files in examples.items():
        for f in files:
            mod = f[:-3].replace("/", ".")
            if only and mod not in only:
                continue
            lab = dict(labels.get(mod, {}))
            lab.update(overrides.get(mod, {}))
            entry = {"chapter": chap, "kind": lab.get("kind", "app"), "missing": [m for m in lab.get("missing", []) if m not in SUPPORTED]}
            if entry["kind"] == "app" and mod in ported:
                entry.update(run_example(fa, mod, corpus.get(mod, [])))
            results[mod] = entry
            if "requests" in entry:
                ok = sum(1 for r in entry["requests"] if not r["diffs"])
                print(f"{mod:50s} {ok}/{len(entry['requests'])}", flush=True)
    path = os.path.join(HERE, "results.json")
    old = json.load(open(path)) if only and os.path.exists(path) else {}
    old.update(results)
    json.dump(old, open(path, "w"), indent=1, default=str)
    write_scoreboard(old, examples)


CAUSES = [
    ("OpenAPI: summary and operationId from the handler's name", r"^openapi .*/(operationId|summary)\b"),
    ("OpenAPI: pydantic's titles (properties, parameters, schemas)", r"^openapi .*/title: only fastapi"),
    ("path converter {name:path}", r"^openapi /paths//files/\{file_path"),
    ("OpenAPI: component names (patapi qualifies them by module)", r"^openapi /(components/schemas/\w+\.\w+|components/schemas/[A-Z]\w*: only fastapi|.*\$ref)"),
    ("OpenAPI: paths keep their trailing slash (patapi drops it)", r"^openapi /paths//(?!.*/(get|post|put|patch|delete|head)(/|:))[^:]*: only (fastapi|patapi)"),
    ("OpenAPI: the validation error schema (input, ctx)", r"^openapi /components/schemas/(HTTPValidationError|ValidationError)"),
    ("OpenAPI: other schema differences", r"^openapi "),
    ("redirect to the path with a trailing slash (307)", r"^status 307 vs"),
    ("path converter {name:path}", r"^status 200 vs 404"),
    ("lax coercion (pydantic takes \"50.5\" for a float, 1 for a bool...)", r"^status 200 vs 422"),
    ("the body's content type is not checked (FastAPI wants a JSON one)", r"^status 422 vs 200"),
    ("validation errors: pydantic's type, msg, input and ctx", r"^body \{\"detail\": \[\{\"type\""),
    ("route refused at registration (a parameter type patapi lacks)", r"^registration"),
]


def request_causes(diffs):
    """A request's differences by cause: a different status is the one
    cause (its headers and body follow from it)."""
    status = [d for d in diffs if d.startswith("status ")]
    if status:
        return {cause_of(status[0]): status[0]}
    by = {}
    for d in diffs:
        by.setdefault(cause_of(d), d)
    return by


def cause_of(d):
    import re
    for name, rx in CAUSES:
        if re.search(rx, d):
            return name
    return "other"


def write_scoreboard(results, examples):
    rows, tot = [], {"apps": 0, "ported": 0, "match": 0, "fragments": 0}
    causes = {}
    seen = set()
    for chap, files in examples.items():
        for f in files:
            mod = f[:-3].replace("/", ".")
            e = results.get(mod)
            if not e or mod in seen:
                continue
            seen.add(mod)
            for r in e.get("requests", []):
                for c, d in request_causes(r["diffs"]).items():
                    n, mods, ex = causes.get(c, (0, set(), d))
                    causes[c] = (n + 1, mods | {mod}, ex)
            if "error" in e and "did not start" in e["error"]:
                n, mods, ex = causes.get("route refused at registration (a parameter type patapi lacks)", (0, set(), e["error"]))
                causes["route refused at registration (a parameter type patapi lacks)"] = (n + 1, mods | {mod}, ex)
            if e["kind"] != "app":
                tot["fragments"] += 1
                rows.append((chap, mod, "fragment", "", ""))
                continue
            tot["apps"] += 1
            if "requests" in e:
                tot["ported"] += 1
                n = len(e["requests"])
                ok = sum(1 for r in e["requests"] if not r["diffs"])
                api = [r for r in e["requests"] if r["openapi"]]
                api_s = "—" if not api else ("same" if not api[0]["diffs"] else "differs")
                full = ok == n
                tot["match"] += full
                rows.append((chap, mod, "**match**" if full else "differs", f"{ok}/{n}", api_s))
            elif "error" in e:
                tot["ported"] += 1
                rows.append((chap, mod, "error: " + e["error"], "", ""))
            else:
                rows.append((chap, mod, "not ported: " + ", ".join(e["missing"]), "", ""))
    lines = ["# patapi against FastAPI: the tutorial's examples", "",
             f"FastAPI {open(os.path.join(HERE, 'FASTAPI_VERSION')).read().strip()}; each example's requests are those FastAPI's own tests send (requests.json).",
             "An example matches when every request gets the same status, significant headers and body (JSON compared as values); `/openapi.json` is compared with key order and `description` ignored.", "",
             f"**{tot['match']} of {tot['apps']} apps match**; {tot['ported']} ported; {tot['fragments']} fragments (no app of their own). "
             f"Over the ported ones, {sum(1 for m in seen for r in results[m].get('requests', []) if not r['diffs'])} of {sum(len(results[m].get('requests', [])) for m in seen)} requests get the same answer.", "",
             "| chapter | example | result | requests | openapi |", "|---|---|---|---|---|"]
    for r in rows:
        lines.append("| " + " | ".join(r) + " |")
    lines += ["", "## Differences by cause", "", "Over the ported examples: the requests each cause affects (a request may have several), the examples, one instance.", "",
              "| cause | requests | examples | instance |", "|---|---|---|---|"]
    for c, (n, mods, ex) in sorted(causes.items(), key=lambda kv: -kv[1][0]):
        lines.append(f"| {c} | {n} | {len(mods)} | `{ex[:140].replace('|', '/')}` |")
    missing = {}
    for mod in seen:
        e = results[mod]
        if e["kind"] == "app" and "requests" not in e and "error" not in e:
            for m in e["missing"] or ["(not ported yet)"]:
                missing[m] = missing.get(m, 0) + 1
    lines += ["", "## Not ported: the features they need", "", "| feature | examples |", "|---|---|"]
    for m, n in sorted(missing.items(), key=lambda kv: -kv[1]):
        lines.append(f"| {m} | {n} |")
    open(os.path.join(HERE, "scoreboard.md"), "w").write("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
