"""The FastAPI features each tutorial example uses that patapi lacks."""
import json, re, sys
src, examples, requests = sys.argv[1], sys.argv[2], sys.argv[3]
ex = json.load(open(examples)); rq = json.load(open(requests))
RULES = [
    ("dependencies", r"\bDepends\(|\bSecurity\("),
    ("security", r"OAuth2|HTTPBasic|HTTPBearer|APIKey|fastapi\.security"),
    ("forms/files", r"\bForm\(|\bFile\(|UploadFile"),
    ("constraints", r"\b(gt|ge|lt|le|min_length|max_length|pattern|regex|max_digits|decimal_places|multiple_of)\s*="),
    ("param metadata", r"\b(alias|title|description|deprecated|include_in_schema|examples?|openapi_examples|json_schema_extra)\s*="),
    ("response_model", r"response_model\s*=|response_model_\w+\s*="),
    ("routers", r"APIRouter|include_router|\.mount\("),
    ("background tasks", r"BackgroundTasks"),
    ("middleware", r"@app\.middleware|add_middleware"),
    ("response classes", r"(JSON|HTML|PlainText|Redirect|Streaming|File|ORJSON|UJSON|EventSource)Response|response_class|StreamingResponse|EventSourceResponse|ServerSentEvent"),
    ("Response parameter", r":\s*Response\b"),
    ("exception handlers", r"exception_handler|RequestValidationError"),
    ("lifespan/events", r"lifespan|on_event"),
    ("static files", r"StaticFiles"),
    ("database", r"sqlmodel|Session\b"),
    ("rich types", r"\b(datetime|date|time|timedelta|UUID|Decimal|HttpUrl|EmailStr|frozenset|bytes|set\[|Set\[|Literal\[|Union\[|\w+ \| \w+ \| )"),
    ("pydantic extras", r"model_config|ConfigDict|field_validator|model_dump\(exclude_unset|Field\(default_factory|BaseModel, Generic"),
    ("operation config", r"tags\s*=\s*\[\s*Tags|summary\s*=|description\s*=|response_description|deprecated\s*=|operation_id|openapi_tags|openapi_url|docs_url|servers\s*="),
    ("model params", r":\s*Annotated\[\w+, (Query|Header|Cookie)\(\)\]"),
    ("jsonable_encoder", r"jsonable_encoder"),
]
out = {}
for chap, files in ex.items():
    for f in files:
        mod = f[:-3].replace("/", ".")
        if mod not in rq:
            out[mod] = {"chapter": chap, "kind": "fragment", "missing": []}
            continue
        code = open(f"{src}/docs_src/{f}").read()
        miss = [name for name, rx in RULES if re.search(rx, code)]
        out[mod] = {"chapter": chap, "kind": "app", "missing": miss, "requests": len(rq[mod])}
json.dump(out, open(sys.argv[4], "w"), indent=1)
apps = [m for m, v in out.items() if v["kind"] == "app"]
free = [m for m in apps if not out[m]["missing"]]
print(len(apps), "apps;", len(free), "with no missing feature detected")
from collections import Counter
c = Counter(x for m in apps for x in out[m]["missing"])
for k, n in c.most_common(): print(f"  {k:20s} {n}")
print("portable now:", " ".join(free))
