# patapi against FastAPI

The aim is a request-by-request equivalent of FastAPI: the same status,
the same significant headers and the same body for the same request,
and the same OpenAPI document up to key order and `description`s. This
test bed measures it on the examples of FastAPI's tutorial ("Tutorial –
User Guide"), with the requests FastAPI's own tests send them.

```
conformance/setup.sh            FastAPI at the pinned commit (FASTAPI_VERSION), uv
python3 conformance/run.py conformance/.fastapi [example ...]
                                 serve each example twice, compare, write
                                 scoreboard.md and results.json
```

`run.py` builds the ports (`ports/`, one module per example, `make_app()`;
the dispatcher is generated), then for each ported example starts the
original under uvicorn and the port, replays the example's requests on
both, and compares:

- the status;
- the headers `content-type`, `location`, `allow`, `set-cookie`,
  `www-authenticate`, `x-*` and `access-control-*` (a server's own
  address in them, and in a body, reads as `testserver`);
- an `x-*` header whose values are decimal numbers on both sides (a
  measurement, such as a process time) compared by its presence;
- the body: JSON as values, anything else byte for byte; two JWTs (a
  token string) whose headers and claims are the same, their time claims
  (`exp`, `iat`, `nbf`) within 5 seconds, compared as equal (each server
  stamps its own clock);
- a body member that is a Python set (its property is `uniqueItems` in
  FastAPI's OpenAPI document) compared as a set: a set's order in Python
  is its hash's, random per process;
- `/openapi.json`: JSON with key order and `description` members ignored,
  its differences listed by path.

An example whose FastAPI test creates files first (a static directory)
has them created the same way for both servers (`SETUP` in run.py); the
port runs in a fresh directory of its own, and the files a server writes
(a SQLite database: `FRESH`) are removed before each starts.

A different status is a request's one cause; the scoreboard groups the
differences by cause. Set `PAT` to the pat binary to use.

Files:

- `FASTAPI_VERSION` — the FastAPI release and commit compared against.
- `examples.json` — the tutorial's examples by chapter (one variant each:
  `Annotated`, newest Python), from the docs' includes.
- `requests.json` — the request corpus: `setup.sh --record` runs FastAPI's
  `tests/test_tutorial` with `record_plugin.py` and keeps each distinct
  request per example.
- `labels.json` — `classify.py`'s reading of each example's source: a
  fragment (no app of its own) or an app, and the FastAPI features it uses
  that patapi lacks (detected by pattern; `overrides.json` corrects them
  where porting showed otherwise).
- `ports/` — the patapi ports: a Python dict result is a `Json` value, an
  `X | None = None` parameter an `Option[X]` (`?x` in the template), a
  model a class.
- `scoreboard.md`, `results.json` — the last run's results.
- `dump.py` — an example's OpenAPI document from both sides (debugging).
