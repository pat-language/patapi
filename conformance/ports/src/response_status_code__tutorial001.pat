"""response_status_code/tutorial001: status 201."""

from patapi.app import App, HTTPException
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def create_item(name: str) -> Json:
    """Create Item.

    name: the name.
    returns: it.
    """
    return JsonObject({"name": JsonStr(name)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/items/?name", create_item, status = 201)
    return app
