"""query_params_str_validations/tutorial011: an optional list query."""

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

def read_items(q: Option[list[str]] = None) -> Json:
    """Read Items.

    q: the values.
    returns: them.
    """
    match q:
        case Some(xs):
            return JsonObject({"q": strs(xs)})
        case None:
            return JsonObject({"q": JsonNull})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?q", read_items)
    return app
