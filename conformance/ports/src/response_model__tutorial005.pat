"""response_model/tutorial005: response_model_include and response_model_exclude."""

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
    """
    name: str
    description: Option[str] = None
    price: float
    tax: float = 10.5

def stored(item_id: str) -> Json:
    """A stored item.

    item_id: the id.
    returns: it.
    """
    var items = JsonObject(
        {"foo": JsonObject({"name": JsonStr("Foo"), "price": JsonFloat(50.2)}), "bar": JsonObject({"name": JsonStr("Bar"), "description": JsonStr("The Bar fighters"), "price": JsonInt(62), "tax": JsonFloat(20.2)}), "baz": JsonObject({"name": JsonStr("Baz"), "description": JsonStr("There goes my baz"), "price": JsonFloat(50.2), "tax": JsonFloat(10.5)})},
    )
    match items.get(item_id):
        case Some(x):
            return x.clone()
        case None:
            return JsonNull

def read_item_name(item_id: str) -> Json:
    """Read Item Name.

    item_id: the id.
    returns: the item.
    """
    return stored(item_id)

def read_item_public_data(item_id: str) -> Json:
    """Read Item Public Data.

    item_id: the id.
    returns: the item.
    """
    return stored(item_id)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/{item_id}/name",
        read_item_name,
        response_model = type_desc(Item),
        response_model_include = ["name", "description"],
    )
    app.get(
        "/items/{item_id}/public",
        read_item_public_data,
        response_model = type_desc(Item),
        response_model_exclude = ["tax"],
    )
    return app
