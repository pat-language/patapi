"""query_params/tutorial005: a required query parameter."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_user_item(item_id: str, needy: str) -> Json:
    """Read User Item.

    item_id: the item.
    needy: required.
    returns: the item.
    """
    return JsonObject({"item_id": JsonStr(item_id), "needy": JsonStr(needy)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}?needy", read_user_item)
    return app
