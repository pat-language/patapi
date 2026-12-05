"""path_params_numeric_validations/tutorial006: float bounds."""

from patapi.app import App, param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(
    item_id: int[title="The ID of the item to get", ge=0, le=1000],
    q: str,
    size: float[gt=0, lt=10.5],
) -> Json:
    """Read Items.

    item_id: the id.
    q: the query.
    size: the size.
    returns: the item.
    """
    var out: dict[str, Json] = {"item_id": JsonInt(item_id)}
    if len(q) > 0:
        out["q"] = JsonStr(q)
    if size != 0.0:
        out["size"] = JsonFloat(size)
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}?q&size", read_items)
    return app
