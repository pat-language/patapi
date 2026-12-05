"""dependencies__tutorial001_02: a function dependency (by type)."""

from patapi.app import App, HTTPException, dep
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def opt_str(x: Option[str] = None) -> Json:
    """An optional string as JSON.

    x: the value.
    returns: it, or null.
    """
    match x:
        case Some(s):
            return JsonStr(s)
        case None:
            return JsonNull

class Commons:
    """The common query parameters (a dict in Python).

    q: a query.
    skip: how many to skip.
    limit: how many at most.
    """
    q: Option[str]
    skip: int
    limit: int

def common_parameters(q: Option[str] = None, skip: int = 0, limit: int = 100) -> Commons:
    """The dependency.

    q: a query.
    skip: how many to skip.
    limit: how many at most.
    returns: them.
    """
    return Commons(q, skip, limit)

def commons_json(c: Commons) -> Json:
    """The commons as the dict Python returns.

    c: them.
    returns: the object.
    """
    return JsonObject({"q": opt_str(c.q), "skip": JsonInt(c.skip), "limit": JsonInt(c.limit)})

def read_items(commons: Commons) -> Json:
    """Read Items.

    commons: the dependency.
    returns: it.
    """
    return commons_json(commons)

def read_users(commons: Commons) -> Json:
    """Read Users.

    commons: the dependency.
    returns: it.
    """
    return commons_json(commons)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.provide(dep(common_parameters, "?q&skip=0&limit=100"))
    app.get("/items/", read_items)
    app.get("/users/", read_users)
    return app
