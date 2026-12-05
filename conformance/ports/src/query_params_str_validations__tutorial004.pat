"""query_params_str_validations/tutorial004: a pattern."""

from patapi.app import App
from std.json import Json, JsonStr, JsonArray, JsonObject

def read_items(q: Option[str[min_length=3, max_length=50, pattern="^fixedquery$"]] = None) -> Json:
    """Read Items.

    q: the query.
    returns: the items, and the query.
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
