"""patapi in process (TestClient): routing, parameters, validation,
bodies, results, errors, hooks, CORS, registration checks."""

from patapi.app import App, HTTPException, Cors, get, post, put, patch, delete, param
from patapi.http import Request, Response, text_response
from patapi.testing import TestClient
from patapi.openapi import openapi_doc
from std.json import json_dumps

@clone
class Tag:
    """A tag.

    name: its name.
    weight: its weight.
    """
    name: str
    weight: float = 1.0

enum Color:
    """A color.

    red: red.
    green: green.
    rgb: by its components.
    """
    red
    green
    rgb(int, int, int)

enum Shade:
    """A shade (a unit enum: fit for a query parameter).

    light: light.
    dark: dark.
    """
    light
    dark

@clone
class Item:
    """An item.

    id: its id.
    name: its name.
    price: its price.
    tags: its tags.
    best: its best tag, when there is one.
    color: its color.
    attrs: free attributes.
    """
    id: int
    name: str
    price: float
    tags: list[Tag] = []
    best: Option[Tag] = None
    color: Color = green
    attrs: dict[str, int] = {}

@clone
class Patch:
    """A partial update (every field optional).

    name: a new name.
    price: a new price.
    """
    name: Option[str] = None
    price: Option[float] = None

def get_item(id: int) -> Item throws HTTPException:
    """An item.

    id: its id.
    returns: it.
    throws HTTPException: 404 for id 0.
    """
    if id == 0:
        raise HTTPException(404, "no item 0", {"x-why": "zero"})
    return Item(
        id,
        "i" + str(id),
        1.5,
        [Tag("a", 2.0)],
        Some(Tag("b", 0.5)),
        rgb(1, 2, 3),
        {"k": 7},
    )

def search(
    q: str,
    limit: int = 10,
    exact: bool = false,
    tag: list[str] = [],
    color: Option[Shade] = None,
) -> list[str]:
    """A search's echo.

    q: the query.
    limit: the most results.
    exact: exact matching.
    tag: the tags.
    color: the color.
    returns: what it got.
    """
    var c = "none"
    match color:
        case Some(x):
            match x:
                case light:
                    c = "light"
                case dark:
                    c = "dark"
        case None:
            pass
    return [q, str(limit), str(exact), ",".join(tag), c]

def create(item: Item) -> Item:
    """Echo a created item.

    item: the body.
    returns: it.
    """
    return item.clone()

def update(id: int, p: Patch) -> list[str]:
    """Echo a patch.

    id: the item.
    p: the patch.
    returns: what changes.
    """
    var out = [str(id)]
    if p.name.is_some():
        out.append("name=" + p.name.unwrap())
    if p.price.is_some():
        out.append("price=" + str(p.price.unwrap()))
    return out

def remove_item(id: int) -> none:
    """Delete (nothing to return).

    id: the item.
    """
    return

def counts(xs: list[int]) -> dict[str, int]:
    """Count a list body by parity.

    xs: the numbers.
    returns: the counts.
    """
    var even = 0
    for x in xs:
        if x % 2 == 0:
            even += 1
    return {"even": even, "odd": len(xs) - even}

def whoami(x_token: str, session: Option[str], req: Request) -> Response:
    """Header, cookie and request parameters.

    x_token: the X-Token header.
    session: the session cookie.
    req: the request.
    returns: a text response.
    """
    return text_response(
        x_token + "|" + session.unwrap_or("-") + "|" + req.method + " " + req.path,
        203,
    )

def boom() -> int throws ValueError:
    """A handler that raises an undeclared-to-HTTP error.

    returns: never.
    throws ValueError: always.
    """
    raise ValueError("kaput")

def maybe(n: int) -> Option[int]:
    """An Option result.

    n: the number.
    returns: it when positive.
    """
    if n > 0:
        return Some(n)
    return None

def two(a: int, b: int) -> int:
    """Two path parameters.

    a: the first.
    b: the second.
    returns: their sum.
    """
    return a + b

def make_app() -> App:
    """The test app.

    returns: it.
    """
    var app = App("t", "0.1")
    app.add(get("/items/{id}", get_item))
    app.add(get("/search?q&limit=10&exact=false&tag&color", search))
    app.add(post("/items", create, status = 201))
    app.add(patch("/items/{id}", update))
    app.add(delete("/items/{id}", remove_item, status = 204))
    app.add(post("/counts", counts))
    app.add(get("/me", whoami, headers = ["x-token"], cookies = ["session"]))
    app.add(get("/boom", boom))
    app.add(get("/maybe/{n}", maybe))
    app.add(get("/add/{a}/{b}", two))
    app.add(get("/panics", panics))
    return app

def panics() -> int:
    """Index out of bounds.

    returns: never.
    """
    var xs: list[int] = []
    return xs[3]

def method_app() -> App:
    """The test app registered with the method form.

    returns: it.
    """
    var app = App("t", "0.1")
    app.get("/items/{id}", get_item)
    app.get("/search?q&limit=10&exact=false&tag&color", search)
    app.post("/items", create, status = 201)
    app.patch("/items/{id}", update)
    app.delete("/items/{id}", remove_item, status = 204)
    app.post("/counts", counts)
    app.get("/me", whoami, headers = ["x-token"], cookies = ["session"])
    app.get("/boom", boom)
    app.get("/maybe/{n}", maybe)
    app.get("/add/{a}/{b}", two)
    app.get("/panics", panics)
    return app

def test_method_form_is_the_add_form():
    """`app.get(...)` registers what `app.add(get(...))` does: the same
    routes, the same OpenAPI document, the same answers (each method
    call reads its handler's own type)."""
    var a = make_app()
    var b = method_app()
    assert len(b.errors) == 0, "; ".join(b.errors)
    assert len(a.routes) == len(b.routes)
    assert json_dumps(a.openapi(), ensure_ascii = false, separators = (",", ":")) == json_dumps(b.openapi(), ensure_ascii = false, separators = (",", ":"))
    var c = TestClient(b)
    assert c.get("/items/42").body == TestClient(make_app()).get("/items/42").body
    assert c.get("/add/2/40").body == "42"
    assert c.post("/items", "{\"name\": 3}").status == 422

def test_path_parameter_typed() throws ValueError:
    """A path parameter reaches the handler as an int; the result is the
    class as an object (nested classes, a list, an Option, an enum with a
    payload, a dict).

    throws ValueError: never.
    """
    var c = TestClient(make_app())
    var r = c.get("/items/42")
    assert r.status == 200, r.body
    assert r.body == "{\"id\":42,\"name\":\"i42\",\"price\":1.5,\"tags\":[{\"name\":\"a\",\"weight\":2.0}],\"best\":{\"name\":\"b\",\"weight\":0.5},\"color\":{\"rgb\":[1,2,3]},\"attrs\":{\"k\":7}}", r.body
    assert c.get("/add/2/40").body == "42"

def test_not_found_and_method_not_allowed():
    """An unknown path is 404; a known path with another method is 405
    with an Allow header."""
    var c = TestClient(make_app())
    var r = c.get("/nope")
    assert r.status == 404, r.body
    assert r.body == "{\"detail\":\"Not Found\"}", r.body
    var r2 = c.put("/items/1", "{}")
    assert r2.status == 405, r2.body
    assert r2.headers.get("allow").unwrap_or("").contains("PATCH"), r2.headers.get("allow").unwrap_or("")

def test_bad_path_parameter_is_422():
    """A non-integer path parameter is a 422 with FastAPI's shape."""
    var c = TestClient(make_app())
    var r = c.get("/items/abc")
    assert r.status == 422, r.body
    assert r.body.contains("\"loc\":[\"path\",\"id\"]"), r.body

def test_query_defaults_optional_lists_enums():
    """Query parameters: defaults, bools, repeated values into a list, an
    optional enum."""
    var c = TestClient(make_app())
    var r = c.get("/search?q=a%20b")
    assert r.body == "[\"a b\",\"10\",\"false\",\"\",\"none\"]", r.body
    var r2 = c.get("/search?q=x&limit=3&exact=yes&tag=p&tag=q&color=dark")
    assert r2.body == "[\"x\",\"3\",\"true\",\"p,q\",\"dark\"]", r2.body
    var r3 = c.get("/search?limit=x&color=blue")
    assert r3.status == 422, r3.body
    assert r3.body.contains("[\"query\",\"q\"]") and r3.body.contains("[\"query\",\"limit\"]") and r3.body.contains("[\"query\",\"color\"]"), r3.body

def test_body_validated_field_by_field():
    """Bug 1: a string field given a number is a 422, not stored."""
    var c = TestClient(make_app())
    var r = c.post("/items", "{\"id\": 1, \"name\": 5, \"price\": 2}")
    assert r.status == 422, r.body
    assert r.body.contains("[\"body\",\"name\"]") and r.body.contains("\"string_type\"") and r.body.contains("Input should be a valid string"), r.body
    var r2 = c.post(
        "/items",
        "{\"id\": 1, \"name\": \"x\", \"price\": 2, \"tags\": [{\"name\": 3}], \"color\": \"blue\"}",
    )
    assert r2.status == 422, r2.body
    assert r2.body.contains("[\"body\",\"tags\",0,\"name\"]"), r2.body
    assert r2.body.contains("[\"body\",\"color\"]"), r2.body

def test_body_defaults_options_and_status():
    """Defaults and missing Options fill in; the route's status is used;
    an int is accepted for a float."""
    var c = TestClient(make_app())
    var r = c.post("/items", "{\"id\": 1, \"name\": \"é😀\", \"price\": 2}")
    assert r.status == 201, r.body
    assert r.body == "{\"id\":1,\"name\":\"é😀\",\"price\":2.0,\"tags\":[],\"best\":null,\"color\":\"green\",\"attrs\":{}}", r.body

def test_empty_object_body():
    """Bug 2: `{}` is an object (all fields optional here)."""
    var c = TestClient(make_app())
    var r = c.patch("/items/3", "{}")
    assert r.status == 200, r.body
    assert r.body == "[\"3\"]", r.body
    var r2 = c.patch("/items/3", "{\"price\": 1}")
    assert r2.body == "[\"3\",\"price=1.0\"]", r2.body

def test_bad_json_and_missing_body():
    """Invalid JSON and a missing body are 422s."""
    var c = TestClient(make_app())
    var r = c.post("/items", "{bad")
    assert r.status == 422 and r.body.contains("JSON decode error"), r.body
    var r2 = c.post("/items", "")
    assert r2.status == 422 and r2.body.contains("[\"body\"]"), r2.body

def test_dict_and_list_bodies_and_results():
    """Bug 3: a dict result is an object; a list body is validated."""
    var c = TestClient(make_app())
    var r = c.post("/counts", "[1, 2, 3, 4, 6]")
    assert r.body == "{\"even\":3,\"odd\":2}", r.body
    var r2 = c.post("/counts", "[1, \"x\"]")
    assert r2.status == 422 and r2.body.contains("[\"body\",1]"), r2.body

def test_option_result():
    """Bug 4: an Option result is its value or null."""
    var c = TestClient(make_app())
    assert c.get("/maybe/5").body == "5"
    assert c.get("/maybe/0").body == "null"

def test_http_exception_and_500():
    """Bug 10: a handler raises HTTPException for a 404 with its headers;
    any other raise is a 500."""
    var c = TestClient(make_app())
    var r = c.get("/items/0")
    assert r.status == 404, r.body
    assert r.body == "{\"detail\":\"no item 0\"}", r.body
    assert r.headers.get("x-why").unwrap_or("") == "zero"
    var r2 = c.get("/boom")
    assert r2.status == 500, r2.body
    assert r2.body == "Internal Server Error" and r2.content_type.starts_with("text/plain"), r2.body

def test_panic_is_a_500_and_the_app_goes_on():
    """A handler that panics (an index out of bounds) answers Starlette's
    plain-text 500, and the next request is served."""
    var c = TestClient(make_app())
    var r = c.get("/panics")
    assert r.status == 500, r.body
    assert r.body == "Internal Server Error", r.body
    assert c.get("/add/2/40").body == "42"

def test_no_content():
    """A 204 route answers an empty body."""
    var c = TestClient(make_app())
    var r = c.delete("/items/1")
    assert r.status == 204 and r.body == "", r.body

def test_headers_cookies_request_and_response():
    """Header (any case, with dashes) and cookie parameters, the Request,
    and a Response result as it is."""
    var c = TestClient(make_app())
    var r = c.get("/me", {"X-Token": "t1", "Cookie": "a=1; session=s9"})
    assert r.status == 203, r.body
    assert r.body == "t1|s9|GET /me", r.body
    var r2 = c.get("/me")
    assert r2.status == 422 and r2.body.contains("[\"header\",\"x-token\"]"), r2.body

def deny(req: Request) -> Option[Response]:
    """A before hook: deny /items/13.

    req: the request.
    returns: a 403 for it.
    """
    if req.path == "/items/13":
        return Some(text_response("no", 403))
    return None

def stamp(req: Request, res: Response) -> Response:
    """An after hook: add a header.

    req: the request.
    res: the response.
    returns: it, stamped.
    """
    var out = res.clone()
    out.headers["x-stamp"] = req.method
    return out

def test_middleware_hooks():
    """Before hooks can answer; after hooks see every response."""
    var app = make_app()
    app.use_before(deny)
    app.use_after(stamp)
    var c = TestClient(app)
    var r = c.get("/items/13")
    assert r.status == 403, r.body
    assert r.headers.get("x-stamp").unwrap_or("") == "GET"
    assert c.get("/items/1").headers.get("x-stamp").unwrap_or("") == "GET"

def test_cors():
    """A preflight is answered from the policy; responses carry the
    origin's headers; an unknown origin gets none."""
    var app = make_app()
    app.use_cors(Cors(origins = ["https://a.example"], headers = ["x-token"]))
    var c = TestClient(app)
    var p = c.request(
        "OPTIONS",
        "/items/1",
        "",
        {"Origin": "https://a.example", "Access-Control-Request-Method": "GET"},
    )
    assert p.status == 200, p.body
    assert p.headers.get("access-control-allow-origin").unwrap_or("") == "https://a.example"
    assert p.headers.get("access-control-allow-headers").unwrap_or("") == "Accept, Accept-Language, Content-Language, Content-Type, x-token"
    var r = c.get("/items/1", {"Origin": "https://a.example"})
    assert r.headers.get("access-control-allow-origin").unwrap_or("") == "https://a.example"
    var r2 = c.get("/items/1", {"Origin": "https://evil.example"})
    assert r2.headers.get("access-control-allow-origin").is_none()
    var bad = c.request(
        "OPTIONS",
        "/items/1",
        "",
        {"Origin": "https://a.example", "Access-Control-Request-Method": "TRACE"},
    )
    assert bad.status == 400, bad.body

def bad_handler(id: str, body: int, extra: int) -> int:
    """More parameters than the route gives: a body, then one too many.

    id: the id.
    body: the body.
    extra: one too many.
    returns: 0.
    """
    return 0

def struct_query(q: Item) -> int:
    """A class as a query parameter.

    q: not allowed.
    returns: 0.
    """
    return 0

def test_registration_checks() throws ValueError:
    """A handler that does not line up with its route is reported at
    registration, and the app refuses to serve.

    throws ValueError: never.
    """
    var app = App("t", "0.1")
    app.add(get("/x/{id}/{other}", bad_handler))
    app.add(get("/y?q", struct_query))
    app.add(get("/z?a=abc", two))
    app.add(get("/w?nope", two))
    app.add(get("/v", two, params = [param("c")]))
    assert len(app.errors) == 5, "; ".join(app.errors)
    assert app.errors[1].contains("query parameter `q`"), app.errors[1]
    assert app.errors[2].contains("default `abc`"), app.errors[2]
    assert app.errors[3].contains("no parameter of that name"), app.errors[3]
    assert app.errors[4].contains("no parameter `c`"), app.errors[4]
    var failed = false
    try:
        app.check()
    except ValueError:
        failed = true
    assert failed
    var c = TestClient(app)
    assert c.get("/x/1/2").status == 500

def test_many_requests_reuse_memory():
    """Bug 11: values cross by reference counting (20000 requests; the
    leak check in tools/leak_check.sh measures the memory)."""
    var c = TestClient(make_app())
    for i in range(2000):
        var r = c.post(
            "/items",
            "{\"id\": 1, \"name\": \"x\", \"price\": 2, \"tags\": [{\"name\": \"t\"}]}",
        )
        assert r.status == 201, r.body
