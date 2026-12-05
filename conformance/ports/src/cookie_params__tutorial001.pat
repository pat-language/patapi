"""cookie_params/tutorial001: an optional cookie."""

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

def read_items(ads_id: Option[str] = None) -> Json:
    """Read Items.

    ads_id: the cookie.
    returns: it.
    """
    return JsonObject({"ads_id": opt_str(ads_id)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, cookies = ["ads_id"])
    return app
