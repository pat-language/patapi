"""path_params/tutorial003b: the same path twice (the first wins)."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_users() -> Json:
    """Read Users.

    returns: names.
    """
    return JsonArray([JsonStr("Rick"), JsonStr("Morty")])

def read_users2() -> Json:
    """Read Users2.

    returns: names.
    """
    return JsonArray([JsonStr("Bean"), JsonStr("Elfo")])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/users", read_users)
    app.get("/users", read_users2)
    return app
