"""path_params/tutorial002: an int path parameter."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_item(item_id: int) -> Json:
    """Read Item.

    item_id: the id.
    returns: it.
    """
    return JsonObject({"item_id": JsonInt(item_id)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}", read_item)
    return app
