"""debugging/tutorial001."""

from patapi.app import App, HTTPException
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def root() -> Json:
    """Root.

    returns: a greeting.
    """
    var a = "a"
    var b = "b" + a
    return JsonObject({"hello world": JsonStr(b)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/", root)
    return app
