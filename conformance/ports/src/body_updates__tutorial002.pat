"""body_updates/tutorial002: a partial update (the fields the body sets: pat has no fields-set, the body's keys tell)."""

from patapi.app import App, HTTPException, param
from patapi.http import Request
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject, json_loads

@clone
class Item:
    """An item.

    name: its name.
    description: its description.
    price: its price.
    tax: its tax.
    tags: its tags.
    """
    name: Option[str] = None
    description: Option[str] = None
    price: Option[float] = None
    tax: float = 10.5
    tags: list[str] = []

def stored(item_id: str) -> Json:
    """A stored item.

    item_id: the id.
    returns: it.
    """
    return JsonObject({"foo": JsonObject({"name": JsonStr("Foo"), "price": JsonFloat(50.2)}), "bar": JsonObject({"name": JsonStr("Bar"), "description": JsonStr("The bartenders"), "price": JsonInt(62), "tax": JsonFloat(20.2)}), "baz": JsonObject({"name": JsonStr("Baz"), "description": JsonNull, "price": JsonFloat(50.2), "tax": JsonFloat(10.5), "tags": JsonArray([])})}).get(item_id).unwrap_or(
        JsonNull,
    )

def read_item(item_id: str) -> Json:
    """Read Item.

    item_id: the id.
    returns: the stored item.
    """
    return stored(item_id)

def update_item(item_id: str, item: Item, request: Request) -> Json throws ValueError:
    """Update Item: the stored item with the fields the body sets.

    item_id: the id.
    item: the update.
    request: the request (its body's keys: the fields set).
    returns: the updated item.
    throws ValueError: never (the body parsed already).
    """
    var out: dict[str, Json] = {}
    var defaults = jsonable_encoder(Item(None, None, None, 10.5, []))
    var update = jsonable_encoder(item)
    var body = json_loads(request.body)
    match defaults:
        case JsonObject(members):
            for k in members:
                var v = stored(item_id).get(k).unwrap_or(members[k])
                if body.get(k).is_some():
                    v = update.get(k).unwrap_or(v)
                out[k] = v
        case _:
            pass
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}", read_item, response_model = type_desc(Item))
    app.patch("/items/{item_id}", update_item, response_model = type_desc(Item))
    return app
