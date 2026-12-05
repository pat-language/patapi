"""app_testing: the app under test."""

from patapi.app import App, HTTPException
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_main() -> Json:
    """Read Main.

    returns: a greeting.
    """
    return JsonObject({"msg": JsonStr("Hello World")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/", read_main)
    return app
