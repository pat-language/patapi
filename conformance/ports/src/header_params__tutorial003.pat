"""header_params/tutorial003: a repeated header."""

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

def read_items(x_token: Option[list[str]] = None) -> Json:
    """Read Items.

    x_token: the header's values.
    returns: them.
    """
    match x_token:
        case Some(xs):
            return JsonObject({"X-Token values": strs(xs)})
        case None:
            return JsonObject({"X-Token values": JsonNull})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, headers = ["x-token"])
    return app
