"""body_updates/tutorial001: replacing a stored item."""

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
    name: Option[str] = None
    description: Option[str] = None
    price: Option[float] = None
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
    return items.get(item_id).unwrap_or(JsonNull)

def update_item(item_id: str, item: Item) -> Json:
    """Update Item.

    item_id: the id.
    item: the new item.
    returns: it, encoded.
    """
    return jsonable_encoder(item)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}", read_item, response_model = type_desc(Item))
    app.put("/items/{item_id}", update_item, response_model = type_desc(Item))
    return app
