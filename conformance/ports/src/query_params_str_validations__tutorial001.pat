"""query_params_str_validations/tutorial001: an optional query."""

from patapi.app import App, HTTPException
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(q: Option[str] = None) -> Json:
    """Read Items.

    q: a query.
    returns: the items.
    """
    var out: dict[str, Json] = {
        "items": JsonArray([JsonObject({"item_id": JsonStr("Foo")}), JsonObject({"item_id": JsonStr("Bar")})]),
    }
    match q:
        case Some(s):
            if len(s) > 0:
                out["q"] = JsonStr(s)
        case None:
            pass
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?q", read_items)
    return app
