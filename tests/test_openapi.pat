"""patapi's OpenAPI document and docs page."""

from patapi.app import App, HTTPException, get, post
from patapi.testing import TestClient
from std.json import Json, json_loads, json_dumps

@clone
class Owner:
    """An owner.

    name: the name.
    """
    name: str

enum Kind:
    """A kind.

    small: small.
    large: large.
    """
    small
    large

@clone
class Pet:
    """A pet.

    id: the id.
    name: the name.
    owner: the owner, when known.
    kind: the kind.
    toys: the toys.
    """
    id: int
    name: str
    owner: Option[Owner] = None
    kind: Kind = small
    toys: list[str] = []

def get_pet(id: int, verbose: bool) -> Pet:
    """A pet.

    id: its id.
    verbose: more.
    returns: it.
    """
    return Pet(id, "p", None, small, [])

def add_pet(p: Pet) -> Pet:
    """Echo.

    p: the pet.
    returns: it.
    """
    return p.clone()

def make() -> App:
    """The app.

    returns: it.
    """
    var app = App("pets", "2.0", "Pets.")
    app.add(get("/pets/{id}?verbose=false", get_pet, tags = ["pets"], summary = "Get a pet"))
    app.add(post("/pets", add_pet, status = 201))
    return app

def test_openapi_document() throws ValueError:
    """The document names every path, parameter, body and response; the
    models are components referenced by $ref; the validation error
    schema is there.

    throws ValueError: the document is not JSON.
    """
    var c = TestClient(make())
    var r = c.get("/openapi.json")
    assert r.status == 200, r.body
    var doc = json_loads(r.body)
    var t = r.body
    assert t.contains("\"openapi\":\"3.1.0\""), t
    assert t.contains("\"info\":{\"title\":\"pets\",\"description\":\"Pets.\",\"version\":\"2.0\"}"), t
    assert t.contains("\"/pets/{id}\":{\"get\":{\"tags\":[\"pets\"],\"summary\":\"Get a pet\""), t
    assert t.contains("{\"name\":\"id\",\"in\":\"path\",\"required\":true,\"schema\":{\"type\":\"integer\",\"title\":\"Id\"}}"), t
    assert t.contains("{\"name\":\"verbose\",\"in\":\"query\",\"required\":false,\"schema\":{\"type\":\"boolean\",\"default\":false,\"title\":\"Verbose\"}}"), t
    assert t.contains("\"requestBody\":{\"content\":{\"application/json\":{\"schema\":{\"$ref\":\"#/components/schemas/Pet\"}}},\"required\":true}"), t
    assert t.contains("\"201\":{\"description\":\"Successful Response\",\"content\":{\"application/json\":{\"schema\":{\"$ref\":\"#/components/schemas/Pet\"}}}}"), t
    assert t.contains("\"Pet\":{\"properties\":{"), t
    assert t.contains("\"owner\":{\"anyOf\":[{\"$ref\":\"#/components/schemas/Owner\"},{\"type\":\"null\"}]}"), t
    assert t.contains("\"required\":[\"id\",\"name\"]"), t
    assert t.contains("\"Kind\":{\"type\":\"string\",\"enum\":[\"small\",\"large\"],\"title\":\"Kind\"}"), t
    assert t.contains("\"HTTPValidationError\""), t
    assert t.contains("\"422\":{\"description\":\"Validation Error\""), t

def test_docs_page():
    """The docs pages are FastAPI's: Swagger UI on /docs (reading
    /openapi.json), its OAuth2 redirect page, ReDoc on /redoc; an app
    moves or drops them by their URLs."""
    var c = TestClient(make())
    var r = c.get("/docs")
    assert r.status == 200
    assert r.content_type.starts_with("text/html")
    assert r.body.contains("<title>pets - Swagger UI</title>"), r.body
    assert r.body.contains("url: '/openapi.json',"), r.body
    assert r.body.contains("oauth2RedirectUrl: window.location.origin + '/docs/oauth2-redirect',"), r.body
    assert c.get("/docs/oauth2-redirect").body.contains("Swagger UI: OAuth2 Redirect")
    assert c.get("/redoc").body.contains("<redoc spec-url=\"/openapi.json\"></redoc>")
    var app = make()
    app.docs_url = "/documentation"
    app.redoc_url = ""
    var d = TestClient(app)
    assert d.get("/docs").status == 404
    assert d.get("/redoc").status == 404
    assert d.get("/documentation").status == 200
