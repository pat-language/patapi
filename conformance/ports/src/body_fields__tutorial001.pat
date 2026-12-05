"""body_fields/tutorial001: fields' titles, descriptions and constraints; an embedded body."""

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
    description: Option[str[title="The description of the item", max_length=300]] = None
    price: float[gt=0, description="The price must be greater than zero"]
    tax: Option[float] = None

def update_item(item_id: int, item: Item) -> Json:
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
    app.put("/items/{item_id}", update_item, params = [param("item", embed = true)])
    return app
