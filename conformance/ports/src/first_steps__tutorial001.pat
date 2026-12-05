"""first_steps/tutorial001: the smallest app."""

from patapi.app import App
from std.json import Json, JsonObject, JsonStr

def root() -> Json:
    """Read Root.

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
