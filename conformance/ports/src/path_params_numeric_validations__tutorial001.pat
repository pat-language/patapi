"""path_params_numeric_validations/tutorial001: a path parameter's title, a query alias."""

from patapi.app import App, param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(item_id: int[title="The ID of the item to get"], q: Option[str] = None) -> Json:
    """Read Items.

    item_id: the id.
    q: the query.
    returns: the item.
    """
    var out: dict[str, Json] = {"item_id": JsonInt(item_id)}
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
    app.get("/items/{item_id}?item-query", read_items, params = [param("q", alias = "item-query")])
    return app
