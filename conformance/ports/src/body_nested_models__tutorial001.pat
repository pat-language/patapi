"""body_nested_models/tutorial001: an untyped list field."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

class Item:
    """An item.

    name: its name.
    description: its description.
    price: its price.
    tax: its tax.
    tags: anything.
    """
    name: str
    description: Option[str] = None
    price: float
    tax: Option[float] = None
    tags: list[Json] = []

def update_item(item_id: int, item: Item) -> Json:
    """Update Item.

    item_id: the id.
    item: the item.
    returns: both.
    """
    return JsonObject({"item_id": JsonInt(item_id), "item": item_json(item)})

def item_json(item: Item) -> Json:
    """The item as JSON.

    item: the item.
    returns: its members.
    """
    return JsonObject(
        {"name": JsonStr(item.name), "description": opt_str(item.description), "price": JsonFloat(item.price), "tax": opt_float(item.tax), "tags": JsonArray(item.tags.clone())},
    )

def opt_str(x: Option[str] = None) -> Json:
    """An optional string as JSON.

    x: the value.
    returns: it, or null.
    """
    match x:
        case Some(s):
            return JsonStr(s)
        case None:
            return JsonNull

def opt_float(x: Option[float] = None) -> Json:
    """An optional float as JSON.

    x: the value.
    returns: it, or null.
    """
    match x:
        case Some(f):
            return JsonFloat(f)
        case None:
            return JsonNull

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put("/items/{item_id}", update_item)
    return app
