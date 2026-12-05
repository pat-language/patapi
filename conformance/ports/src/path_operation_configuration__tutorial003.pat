"""path_operation_configuration/tutorial003: a summary and a description."""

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
    tags: its tags.
    """
    name: str
    description: Option[str] = None
    price: float
    tax: Option[float] = None
    tags: set[str] = (set())

def create_item(item: Item) -> Item:
    """Create Item.

    item: the item.
    returns: it.
    """
    return item.clone()

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post(
        "/items/",
        create_item,
        summary = "Create an item",
        description = "Create an item with all the information, name, description, price, tax and a set of unique tags",
    )
    return app
