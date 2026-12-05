"""dependencies/tutorial005: sub-dependencies."""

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

class Query:
    """The query extractor's result.

    v: the query.
    """
    v: Option[str]

class QueryOrCookie:
    """The query or the cookie.

    v: the value.
    """
    v: Option[str]

def query_extractor(q: Option[str] = None) -> Query:
    """The query.

    q: the query.
    returns: it.
    """
    return Query(q)

def query_or_cookie_extractor(q: Query, last_query: Option[str] = None) -> QueryOrCookie:
    """The query, else the last one's cookie.

    q: the query.
    last_query: the cookie.
    returns: one of them.
    """
    match q.v:
        case Some(s):
            if len(s) > 0:
                return QueryOrCookie(Some(s))
        case None:
            pass
    return QueryOrCookie(last_query)

def read_query(query_or_default: QueryOrCookie) -> Json:
    """Read Query.

    query_or_default: the dependency.
    returns: it.
    """
    return JsonObject({"q_or_cookie": opt_str(query_or_default.v)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.provide(dep(query_extractor, "?q"))
    app.provide(dep(query_or_cookie_extractor, cookies = ["last_query"]))
    app.get("/items/", read_query)
    return app
