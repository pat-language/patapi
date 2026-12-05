"""query_params_str_validations/tutorial010: an alias, a deprecated parameter."""

from patapi.app import App, param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(
    q: Option[str[title="Query string", description="Query string for the items to search in the database that have a good match", min_length=3, max_length=50, pattern="^fixedquery$", deprecated=true]] = None,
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
    app.get("/items/?item-query", read_items, params = [param("q", alias = "item-query")])
    return app
