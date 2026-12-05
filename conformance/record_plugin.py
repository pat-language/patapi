"""pytest plugin: record every request FastAPI's tutorial tests send, by example module."""
import base64, json, os, sys
from starlette.testclient import TestClient

OUT = os.environ["RECORD_OUT"]
DEFAULT = {"host", "user-agent", "accept", "accept-encoding", "connection", "content-length"}
_by_app = {}
_log = {}


def _module_of(app):
    key = id(app)
    if key not in _by_app:
        name = None
        for mname, m in list(sys.modules.items()):
            if mname.startswith("docs_src.") and getattr(m, "app", None) is app:
                name = mname[len("docs_src."):]
                break
        _by_app[key] = name
    return _by_app[key]


_send = TestClient.send


def send(self, request, *a, **k):
    mod = _module_of(self.app)
    if mod:
        body = request.read()
        hdrs = [[k2.decode() if isinstance(k2, bytes) else k2, v.decode() if isinstance(v, bytes) else v]
                for k2, v in request.headers.raw]
        hdrs = [[k2, v] for k2, v in hdrs if k2.lower() not in DEFAULT]
        url = request.url
        target = url.raw_path.decode()
        _log.setdefault(mod, []).append({
            "method": request.method, "target": target, "headers": hdrs,
            "body": base64.b64encode(body).decode(),
            "test": os.environ.get("PYTEST_CURRENT_TEST", "").split(" ")[0],
        })
    return _send(self, request, *a, **k)


TestClient.send = send


def pytest_sessionfinish(session, exitstatus):
    # one entry per distinct request, in first-seen order
    out = {}
    for mod, reqs in _log.items():
        seen, uniq = set(), []
        for r in reqs:
            key = json.dumps([r["method"], r["target"], r["headers"], r["body"]])
            if key not in seen:
                seen.add(key)
                uniq.append(r)
        out[mod] = uniq
    json.dump(out, open(OUT, "w"), indent=1, sort_keys=True)
