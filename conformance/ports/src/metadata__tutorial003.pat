"""metadata/tutorial003: the docs' URLs."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items() -> Json:
    """Read Items.

    returns: the answer.
    """
    return JsonArray([JsonObject({"name": JsonStr("Foo")})])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.docs_url = "/documentation"
    app.redoc_url = ""
    app.get("/items/", read_items)
    return app
