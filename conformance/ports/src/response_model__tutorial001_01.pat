"""response_model/tutorial001_01: models in and out (the return type is the response model)."""

from patapi.app import App, HTTPException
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
    tags: list[str] = []

def create_item(item: Item) -> Item:
    """Create Item.

    item: the item.
    returns: it.
    """
    return item.clone()

def read_items() -> list[Item]:
    """Read Items.

    returns: two items.
    """
    return [Item("Portal Gun", None, 42.0, None, []), Item("Plumbus", None, 32.0, None, [])]

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/items/", create_item)
    app.get("/items/", read_items)
    return app
