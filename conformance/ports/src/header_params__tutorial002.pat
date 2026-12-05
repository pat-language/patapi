"""header_params/tutorial002: a header with an underscore in its name."""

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

def read_items(strange_header: Option[str] = None) -> Json:
    """Read Items.

    strange_header: the header.
    returns: it.
    """
    return JsonObject({"strange_header": opt_str(strange_header)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, headers = ["strange_header"])
    return app
