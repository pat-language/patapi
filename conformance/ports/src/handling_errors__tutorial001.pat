"""handling_errors/tutorial001: HTTPException."""

from patapi.app import App, HTTPException
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_item(item_id: str) -> Json throws HTTPException:
    """Read Item.

    item_id: the id.
    returns: the item.
    throws HTTPException: 404 for an unknown id.
    """
    if item_id != "foo":
        raise HTTPException(404, "Item not found")
    return JsonObject({"item": JsonStr("The Foo Wrestlers")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}", read_item)
    return app
