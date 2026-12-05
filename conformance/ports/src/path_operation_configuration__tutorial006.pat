"""path_operation_configuration/tutorial006: a deprecated operation."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items() -> Json:
    """Read Items.

    returns: the answer.
    """
    return JsonArray([JsonObject({"name": JsonStr("Foo"), "price": JsonInt(42)})])

def read_users() -> Json:
    """Read Users.

    returns: the answer.
    """
    return JsonArray([JsonObject({"username": JsonStr("johndoe")})])

def read_elements() -> Json:
    """Read Elements.

    returns: the answer.
    """
    return JsonArray([JsonObject({"item_id": JsonStr("Foo")})])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, tags = ["items"])
    app.get("/users/", read_users, tags = ["users"])
    app.get("/elements/", read_elements, tags = ["items"], deprecated = true)
    return app
