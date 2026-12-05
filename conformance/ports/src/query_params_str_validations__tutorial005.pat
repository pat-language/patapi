"""query_params_str_validations/tutorial005: a default."""

from patapi.app import App
from std.json import Json, JsonStr, JsonArray, JsonObject

def read_items(q: str[min_length=3] = "fixedquery") -> Json:
    """Read Items.

    q: the query.
    returns: the items, and the query.
    """
    var out: dict[str, Json] = {
        "items": JsonArray([JsonObject({"item_id": JsonStr("Foo")}), JsonObject({"item_id": JsonStr("Bar")})]),
    }
    if len(q) > 0:
        out["q"] = JsonStr(q)
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?q=fixedquery", read_items)
    return app
