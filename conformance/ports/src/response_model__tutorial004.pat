"""response_model/tutorial004: response_model_exclude_unset."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject
from patdyn.rich import HttpUrl, EmailStr, UUID

@clone
class Item:
    """A model.

    name: its name.
    description: its description.
    price: its price.
    tax: its tax.
    tags: its tags.
    """
    name: str
    description: Option[str] = None
    price: float
    tax: float = 10.5
    tags: list[str] = []

def read_item(item_id: str) -> Json:
    """Read Item.

    item_id: the id.
    returns: the stored item.
    """
    var items = JsonObject(
        {"foo": JsonObject({"name": JsonStr("Foo"), "price": JsonFloat(50.2)}), "bar": JsonObject({"name": JsonStr("Bar"), "description": JsonStr("The bartenders"), "price": JsonInt(62), "tax": JsonFloat(20.2)}), "baz": JsonObject({"name": JsonStr("Baz"), "description": JsonNull, "price": JsonFloat(50.2), "tax": JsonFloat(10.5), "tags": JsonArray([])})},
    )
    match items.get(item_id):
        case Some(x):
            return x.clone()
        case None:
            return JsonNull

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/{item_id}",
        read_item,
        response_model = type_desc(Item),
        response_model_exclude_unset = true,
    )
    return app
