"""body_nested_models/tutorial002: a list[str] field (the model returned as it is)."""

from patapi.app import App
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

def update_item(item_id: int, item: Item) -> Json:
    """Update Item (an untyped result in Python).

    item_id: the id.
    item: the item.
    returns: both.
    """
    var tags: list[Json] = []
    for t in item.tags:
        tags.append(JsonStr(t))
    return JsonObject(
        {"item_id": JsonInt(item_id), "item": JsonObject({"name": JsonStr(item.name), "description": opt_str(item.description), "price": JsonFloat(item.price), "tax": opt_float(item.tax), "tags": JsonArray(tags)})},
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
