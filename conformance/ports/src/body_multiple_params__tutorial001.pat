"""body_multiple_params/tutorial001: path, query and an optional body."""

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
    item_id: int[title="The ID of the item to get", ge=0, le=1000],
    q: Option[str] = None,
    item: Option[Item] = None,
) -> Json:
    """Update Item.

    item_id: the id.
    q: the query.
    item: the item.
    returns: what was given.
    """
    var out: dict[str, Json] = {"item_id": JsonInt(item_id)}
    match q:
        case Some(s):
            if len(s) > 0:
                out["q"] = JsonStr(s)
        case None:
            pass
    match item:
        case Some(i):
            out["item"] = jsonable_encoder(i)
        case None:
            pass
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put("/items/{item_id}?q", update_item)
    return app
