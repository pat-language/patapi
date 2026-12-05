# patapi

A FastAPI-like web framework in [pat](https://github.com/pat-language/pat): typed handlers, request
validation, JSON in and out, OpenAPI 3.1 with Swagger UI, an HTTP/1.1
server on `std.net` (one coroutine per connection, keep-alive, chunked
bodies, size limits), middleware hooks, CORS, and a TestClient.

## Use it

In your project's `pat.toml` (pat 0.7.4 or later):

```toml
[dependencies]
patapi = { github = "pat-language/patapi", tag = "v0.1.0" }
```

pat fetches it on the next build and records the commit in `pat.lock`.

## Quick start

```sh
pat run                  # the demo CRUD app on 127.0.0.1:8000 (src/patapi.pat)
pat build --release      # target/release/patapi
cd tests && pat test     # the tests
tools/demo_check.sh      # the release demo against a curl script
```

```sh
curl http://127.0.0.1:8000/users/1
curl "http://127.0.0.1:8000/users?skip=1&limit=1&order=by_name"
curl -X POST -d '{"name": "hopper"}' http://127.0.0.1:8000/users
open http://127.0.0.1:8000/docs
```

## Writing an app

```pat
from patapi.app import App, HTTPException, param

@clone
class User:
    """A user.

    id: its id.
    name: its name.
    email: its address, when known.
    tags: its tags.
    """
    id: int
    name: str
    email: Option[str] = None
    tags: list[str] = []

def get_user(id: int) -> User throws HTTPException:
    ...
    raise HTTPException(404, f"no user {id}")

def list_users(skip: int = 0, limit: int = 10, tag: Option[str] = None) -> list[User]:
    ...

def create_user(u: User) -> User:
    ...

var app = App("my api", "1.0.0")
app.get("/users/{id}", get_user)
app.get("/users?skip&limit&tag", list_users)
app.post("/users", create_user, status = 201)

def main() throws IoError, ValueError:
    app.run("127.0.0.1", 8000)
```

### Parameters

A route's template names the request's values: the path parameters in
braces (Starlette's converters: `{name:path}` takes the rest of the path,
slashes included; `{n:int}`, `{x:float}`), the query parameters after
the `?`; the route's `headers = [...]` and `cookies = [...]` name the
others. Each is matched to the handler's parameter of the same name (a
header's `-` is the parameter's `_`); `param(name, alias = "item-query")`
gives a parameter another name in the request. A handler's other
parameters are:

- a `Request`: the request;
- a `BackgroundTasks`: the request's background tasks;
- a parameter of a type a dependency provides, or one
  `param(name, depends = [...])` names: that dependency's result;
- a form field, a file or a model of them (`param(name, source = "form")`,
  `source = "file"`, an `UploadFile`);
- a class of query, header or cookie parameters (`param(name, source =
  "query" | "header" | "cookie")`: FastAPI's parameter models);
- the body: any JSON-shaped type (a class, a list, a dict, an `Option`,
  a number, a string, a tuple, an enum). Several body parameters are each
  the body's member of their name, as `param(name, embed = true)` makes
  one.

The types and the defaults come from the handler itself (`type_desc`
and the function value's metadata): a parameter without a default is
required, an `Option` one too, as pydantic reads `X | None` without a
default. Path, query, header and cookie parameters are numbers, bools,
strings, chars, unit enums, `HttpUrl`/`EmailStr`/`UUID` or `Json`, an
`Option` of one, or a `list`/`set` of one (each repetition).

A path, query, header or cookie parameter's value goes through the
validators `param(name, after = [validator(f), ...])` names, in order
(pydantic's `AfterValidator`): `f` takes the converted value (an
`Option`'s content) and returns the one the handler gets. A `ValueError`
it throws answers 422 as pydantic does (`value_error`, "Value error, "
and the message). A default is not validated.

```pat
def check_valid_id(id: str) -> str throws ValueError:
    if not (id.starts_with("isbn-") or id.starts_with("imdb-")):
        raise ValueError("Invalid ID format, it must start with \"isbn-\" or \"imdb-\"")
    return id

app.get("/items/?id", read_items, params = [param("id", after = [validator(check_valid_id)])])
```

Registration checks the route against the handler (a name the handler
lacks, a type a query cannot hold, a default that does not parse) and
records the misses in `app.errors`; `app.run` raises `ValueError` listing
them, and a request answers 500 meanwhile.

`app.get(...)`, `post`, `put`, `patch` and `delete` register a route,
with FastAPI's options: `status`, `tags`, `summary`, `description`,
`response_description`, `deprecated`, `include_in_schema`,
`operation_id`, `responses`, `dependencies`, `params`, `response_model`
and its `response_model_include`/`exclude`/`exclude_unset`/
`exclude_defaults`/`exclude_none`, `response_class`.
`app.add(get(...))` is the same route built by the free function first.

### Validation and JSON

A request is read as FastAPI reads it, with pydantic's rules in lax
mode: a path, query, header or cookie value is text validated against
its type (`"5"` is an `int`, `"yes"` a `bool`); a body is JSON when its
`Content-Type` is `application/json` or `application/*+json`; a form is
urlencoded or multipart (an empty value is no value). A model takes an
object whose fields without a default are all present; extra keys are
ignored, refused under `@schema(extra="forbid")`. Every miss is listed in
a 422 with pydantic's type, message, input and context:

```json
{"detail": [{"type": "missing", "loc": ["body", "price"], "msg": "Field required", "input": {"name": "Foo"}}]}
```

A body that is not JSON answers Python's own error (`json_invalid`, at
the character where Python's `json` stops). A result is written by its
type (`jsonable_encoder` does it for any value): a class as an object, an
`Option` as its value or `null`, a unit enum variant as its name, a union
enum (`@schema(union=true)`, `@schema(discriminator="kind")`) as its
payload; std.json's `Json` as it is (a Python handler's dict).
`patdyn.rich`'s `HttpUrl`, `EmailStr` and `UUID` read and write as
pydantic's (a URL normalized, Punycode hosts included).

### Constraints and annotations

pat's type brackets (spec/types.md) carry pydantic's constraints and
JSON Schema's annotations, as FastAPI's `Query(...)`, `Path(...)`,
`Body(...)` and pydantic's `Field(...)`:

```pat
type Limit = int[ge=1, le=100, title="Page size"]

@schema(examples=[{"name": "ada", "age": 36}])
class User:
    name: str[min_length=3, max_length=20, pattern="^[a-z]+$"]
    age: int[ge=0]
    order_by: str[literal=["created_at", "updated_at"]] = "created_at"

def list_users(limit: Limit = 10, q: Option[str[max_length=50, deprecated=true]] = None) -> list[User]:
    ...
```

The constraints are checked where a value comes in (`GET
/users?limit=500` answers pydantic's `less_than_equal`); constraints and
annotations are written into OpenAPI. Patterns are POSIX extended
regular expressions (pat's std.re): `\d` is `[0-9]` there.

### Dependencies

FastAPI's `Depends`, by type or by name:

```pat
app.provide(dep(common_parameters, "?q&skip&limit"))  # every parameter of its result type
app.get("/items/", read_items)  # def read_items(commons: Commons)

var current = dep(get_current_user, params = [param("token", depends = [oauth2_scheme])])
app.get("/users/me", read_me, params = [param("user", depends = [current])])

app.get("/admin", admin, dependencies = [dep(verify_token, headers = ["x-token"])])
app.dependencies = [dep(verify_key, headers = ["x-key"])]  # every route
```

A dependency runs once a request (the same function with the same
settings is one dependency); one that raises `HTTPException` answers the
request; its parameters' errors join the request's 422 and its
parameters appear in the route's OpenAPI operation. A dependency
declared `-> Iterator[T]` is one with `yield`: the handler gets its first
item; once the handler has answered, the dependency resumes, the
handler's error raised at its `yield` (its `except` may turn it into an
`HTTPException`) or, without one, the rest of its code run.

### Responses

- `response_model = type_desc(UserOut)` validates the result as that
  type and drops the other fields; `response_model_include`, `exclude`,
  `exclude_unset` (a `Json` result's absent keys), `exclude_defaults`,
  `exclude_none` shape it further.
- `patapi.responses`: `JSONResponse`, `HTMLResponse`,
  `PlainTextResponse`, `RedirectResponse` make a `Response`, which a
  handler returns as it is; `response_class = "text/html"` sends a `str`
  result as that type.
- A handler declared `-> Iterator[T]` streams its items: JSON Lines, or
  server-sent events under `response_class = EventSourceResponse`
  (`ServerSentEvent` items set the event, the id, the retry, a comment,
  raw data).

### Errors

- `raise HTTPException(status, detail, headers)` (declare `throws
  HTTPException`) answers `{"detail": detail}` with that status.
- `app.exception_handler(handler)` answers an exception with a handler
  `fn(Request, E) -> Response` (its type names `E`); `HTTPException`'s
  handler takes Starlette's 404 and 405 too, `RequestValidationError`'s
  a request that does not validate. `http_exception_handler` and
  `request_validation_exception_handler` are FastAPI's own.
- Any other raised error, or a panic, is Starlette's plain-text 500
  (`Internal Server Error`, the error on stderr).
- Unknown path: 404; the path with or without its trailing slash when a
  route has that one: a 307 to it. Known path, other method: 405 with
  `Allow`.
- Malformed request: 400; head over `limits.head` bytes: 431; body over
  `limits.body` bytes: 413; HTTP/2 framing: 505.

### Routers, static files, security

```pat
var items = APIRouter("/items", ["items"], [dep(get_token_header, headers = ["x-token"])])
items.get("/{item_id}", read_item)
app.include_router(items)
app.include_router(admin, prefix = "/admin", tags = ["admin"])
app.mount("/static", StaticFiles("static"))

var oauth2_scheme = OAuth2PasswordBearer("token")  # patapi.security
app.post("/token", login, params = [param("form_data", source = "form")])  # an OAuth2PasswordRequestForm
```

### Middleware, CORS, background tasks, metadata, testing

```pat
app.middleware(add_process_time)  # fn(Request, fn(Request) -> Response) -> Response
app.use_cors(Cors(["https://example.org"], ["*"], ["*"], true))  # Starlette's CORSMiddleware
tasks.add_task(lambda: write_log(email))  # a BackgroundTasks parameter: run once the response is sent
app.title = "ChimichangApp"  # summary, description, terms_of_service, contact,
app.openapi_tags = tags_metadata  # license_info, openapi_url, docs_url, redoc_url

var client = TestClient(app)
var r = client.post("/users", "{\"name\": \"ada\"}")
assert r.status == 201
```

`/openapi.json` (OpenAPI 3.1), `/docs` (Swagger UI), its OAuth2
redirect page and `/redoc` are FastAPI's, byte for byte, at the URLs the
app sets (`""` turns one off).

### Databases

[patsql](https://github.com/pat-language/patsql) gives SQLModel's tables and sessions (SQLite today;
its SQL written for PostgreSQL and MySQL too): a session dependency with
`yield`, a table class with its column settings in brackets
(`id: Option[int[primary_key=true]] = None`), `session.add(hero)`
returning the stored row. conformance/ports/src/sql_databases__*.pat are
FastAPI's SQL tutorial on it.

## Against FastAPI

`conformance/` replays FastAPI's tutorial examples, with the requests
FastAPI's own tests send them, against the original apps and their
patapi ports, and writes `conformance/scoreboard.md`: which examples
answer every request as FastAPI does, the differences by cause, and the
features the others need (see conformance/README.md).

## Layout

```
patapi/
  pat.toml          [package] entry = "src/patapi.pat"; [pat] commit
  src/
    patapi.pat      the demo app
    app.pat         App, APIRouter, routes, dependencies, dispatch,
                    validation, exception handlers, CORS, the server
    routing.pat     templates, path matching, a route's settings
    http.pat        Request, Response, forms and files, BackgroundTasks,
                    the HTTP/1.1 reader and writer, URLs
    openapi.pat     the OpenAPI document and the docs pages
    responses.pat   JSONResponse, HTMLResponse, ..., ServerSentEvent
    security.pat    OAuth2PasswordBearer, OAuth2PasswordRequestForm
    encoders.pat    jsonable_encoder
    testing.pat     TestClient
  tests/            its own project (tests/pat.toml depends on ../src)
  tools/            demo_check.sh (curl script), leak_check.sh
  conformance/      the test bed against FastAPI (scoreboard.md)
```

It depends on pat's std.json (the `Json` value) and on
[patdyn](https://github.com/pat-language/patdyn): `patdyn.types` (type descriptions), `patdyn.typed`
(values to and from JSON by type, typed dynamic calls, generators driven
dynamically) and `patdyn.rich` (URLs, e-mail addresses, UUIDs).

## Concurrency and failures

- Each connection is a task on pat's thread pool (one thread a core, or
  `PAT_THREADS`): handlers are synchronous and run in parallel, so a slow
  handler holds its own connection, not the server.
- A handler that raises anything but `HTTPException`, or panics (an index
  out of bounds, `unwrap()` on `None`), answers Starlette's `500` with
  the plain text `Internal Server Error`; the error goes to stderr and
  the server goes on. A panic is caught at the request's boundary: the
  values the handler held at that moment are not freed.

## Limits

- HTTP/1.1 without TLS; no HTTP/2, no WebSockets.
- A stream's response is written once the generator ends (its items in
  one body), not item by item.
- pat has no inheritance: a model that extends another is a class with
  the other's fields first.
- Compiled modes only: patdyn calls handlers through the runtime's
  dynamic call, which the interpreter does not have.

## License

Licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or
  <http://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or
  <http://opensource.org/licenses/MIT>)

at your option.

### Contribution

Unless you explicitly state otherwise, any contribution intentionally
submitted for inclusion in the work by you, as defined in the Apache-2.0
license, shall be dual licensed as above, without any additional terms or
conditions.
