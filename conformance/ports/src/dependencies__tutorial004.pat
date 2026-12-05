"""dependencies__tutorial004: a class as a dependency."""

from patapi.app import App, HTTPException, dep
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

class CommonQueryParams:
    """The common query parameters (a class in Python).

    q: a query.
    skip: how many to skip.
    limit: how many at most.
    """
    q: Option[str]
    skip: int
    limit: int

def common_query_params(
    q: Option[str] = None,
    skip: int = 0,
    limit: int = 100,
) -> CommonQueryParams:
    """The class as a dependency (its constructor).

    q: a query.
    skip: how many to skip.
    limit: how many at most.
    returns: them.
    """
    return CommonQueryParams(q, skip, limit)

def read_items(commons: CommonQueryParams) -> Json:
    """Read Items.

    commons: the dependency.
    returns: the query and the items.
    """
    var db = ["Foo", "Bar", "Baz"]
    var out: dict[str, Json] = {}
    match commons.q:
        case Some(s):
            if len(s) > 0:
                out["q"] = JsonStr(s)
        case None:
            pass
    var items: list[Json] = []
    var i = commons.skip
    if i < 0:
        i = 0
    while i < len(db) and i < commons.skip + commons.limit:
        items.append(JsonObject({"item_name": JsonStr(db[i])}))
        i += 1
    out["items"] = JsonArray(items)
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.provide(dep(common_query_params, "?q&skip=0&limit=100"))
    app.get("/items/", read_items)
    return app
