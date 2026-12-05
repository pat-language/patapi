"""body/tutorial002: a model body, a computed member."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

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

def item_fields(item: Item) -> dict[str, Json]:
    """An item's fields, as model_dump gives them.

    item: the item.
    returns: its members.
    """
    return {
        "name": JsonStr(item.name),
        "description": opt_str(item.description),
        "price": JsonFloat(item.price),
        "tax": opt_float(item.tax),
    }

def create_item(item: Item) -> Json:
    """Create Item.

    item: the item.
    returns: it, with its price with tax.
    """
    var out = item_fields(item)
    match item.tax:
        case Some(t):
            out["price_with_tax"] = JsonFloat(item.price + t)
        case None:
            pass
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/items/", create_item)
    return app
