"""extra_models/tutorial004: a list response_model."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject
from patdyn.rich import HttpUrl, EmailStr, UUID

@clone
class Item:
    """A model.

    name: its name.
    description: its description.
    """
    name: str
    description: str

def read_items() -> Json:
    """Read Items.

    returns: the items.
    """
    return JsonArray(
        [JsonObject({"name": JsonStr("Foo"), "description": JsonStr("There comes my hero")}), JsonObject({"name": JsonStr("Red"), "description": JsonStr("It's my aeroplane")})],
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    var items: list[Item] = []
    app.get("/items/", read_items, response_model = type_desc(items))
    return app
