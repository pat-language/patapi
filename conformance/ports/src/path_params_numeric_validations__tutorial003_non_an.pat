"""path_params_numeric_validations/tutorial003_non_an: a titled path parameter."""

from patapi.app import App, param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(item_id: int[title="The ID of the item to get"], q: str) -> Json:
    """Read Items.

    item_id: the id.
    q: the query.
    returns: the item.
    """
    var out: dict[str, Json] = {"item_id": JsonInt(item_id)}
    if len(q) > 0:
        out["q"] = JsonStr(q)
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}?q", read_items)
    return app
