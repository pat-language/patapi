"""schema_extra_example/tutorial004: a body's examples."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Item:
    """An item.

    name: its name.
    description: its description.
    price: its price.
    tax: its tax.
    """
    name: str
    description: Option[str] = None
    price: float
    tax: Option[float] = None

def update_item(
    item_id: int,
    item: Item[examples=[{"name": "Foo", "description": "A very nice Item", "price": 35.4, "tax": 3.2}, {"name": "Bar", "price": "35.4"}, {"name": "Baz", "price": "thirty five point four"}]],
) -> Json:
    """Update Item.

    item_id: the id.
    item: the item.
    returns: both.
    """
    return JsonObject({"item_id": JsonInt(item_id), "item": jsonable_encoder(item)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put("/items/{item_id}", update_item)
    return app
