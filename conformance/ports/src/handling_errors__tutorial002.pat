"""handling_errors/tutorial002: HTTPException with headers."""

from patapi.app import App, HTTPException
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_item_header(item_id: str) -> Json throws HTTPException:
    """Read Item Header.

    item_id: the id.
    returns: the item.
    throws HTTPException: 404 for an unknown id.
    """
    if item_id != "foo":
        raise HTTPException(404, "Item not found", {"X-Error": "There goes my error"})
    return JsonObject({"item": JsonStr("The Foo Wrestlers")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items-header/{item_id}", read_item_header)
    return app
