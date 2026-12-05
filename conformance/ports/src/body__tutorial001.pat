"""body/tutorial001: a model body returned as it is."""

from patapi.app import App
from std.json import Json, JsonNull, JsonFloat, JsonStr, JsonObject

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

def create_item(item: Item) -> Json:
    """Create Item (an untyped result in Python).

    item: the item.
    returns: it.
    """
    return JsonObject(
        {"name": JsonStr(item.name), "description": opt_str(item.description), "price": JsonFloat(item.price), "tax": opt_float(item.tax)},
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
    app.post("/items/", create_item)
    return app
