"""first_steps/tutorial003: a plain (not async) handler."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def root() -> Json:
    """Root.

    returns: a greeting.
    """
    return JsonObject({"message": JsonStr("Hello World")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/", root)
    return app
