"""path_operation_configuration/tutorial002b: tags from an enum (strings here)."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def get_items() -> Json:
    """Get Items.

    returns: the answer.
    """
    return JsonArray([JsonStr("Portal gun"), JsonStr("Plumbus")])

def read_users() -> Json:
    """Read Users.

    returns: the answer.
    """
    return JsonArray([JsonStr("Rick"), JsonStr("Morty")])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", get_items, tags = ["items"])
    app.get("/users/", read_users, tags = ["users"])
    return app
