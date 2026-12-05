"""query_params_str_validations/tutorial008: a title and a description."""

from patapi.app import App, param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(
    q: Option[str[title="Query string", description="Query string for the items to search in the database that have a good match", min_length=3]] = None,
) -> Json:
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
