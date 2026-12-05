"""response_model/tutorial001: response_model on an untyped result."""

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
    tags: list[str] = []

def create_item(item: Item) -> Item:
    """Create Item.

    item: the item.
    returns: it.
    """
    return item.clone()

def read_items() -> Json:
    """Read Items.

    returns: the items, as dicts.
    """
    return JsonArray(
        [JsonObject({"name": JsonStr("Portal Gun"), "price": JsonFloat(42.0)}), JsonObject({"name": JsonStr("Plumbus"), "price": JsonFloat(32.0)})],
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    var items: list[Item] = []
    app.post("/items/", create_item, response_model = type_desc(Item))
    app.get("/items/", read_items, response_model = type_desc(items))
    return app
