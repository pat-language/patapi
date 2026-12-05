"""query_params_str_validations/tutorial012: a list query with a default."""

from patapi.app import App, HTTPException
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

def strs(xs: list[str]) -> Json:
    """Strings as a JSON array.

    xs: the strings.
    returns: the array.
    """
    var out: list[Json] = []
    for x in xs:
        out.append(JsonStr(x))
    return JsonArray(out)

def read_items(q: list[str]) -> Json:
    """Read Items.

    q: the values (foo and bar when none).
    returns: them.
    """
    return JsonObject({"q": strs(q)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?q=foo&q=bar", read_items)
    return app
