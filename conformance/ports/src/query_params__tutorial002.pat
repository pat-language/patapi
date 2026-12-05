"""query_params/tutorial002: an optional query parameter."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_item(item_id: str, q: Option[str] = None) -> Json:
    """Read Item.

    item_id: the id.
    q: a query.
    returns: the item.
    """
    match q:
        case Some(s):
            if len(s) > 0:
                return JsonObject({"item_id": JsonStr(item_id), "q": JsonStr(s)})
        case None:
            pass
    return JsonObject({"item_id": JsonStr(item_id)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}?q", read_item)
    return app
