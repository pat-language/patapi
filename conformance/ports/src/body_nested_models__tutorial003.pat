"""body_nested_models/tutorial003: a set of tags."""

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
    tax: Option[float] = None
    tags: set[str] = set()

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
    app.put("/items/{item_id}", update_item)
    return app
