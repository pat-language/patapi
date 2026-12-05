"""body_multiple_params/tutorial002: two bodies."""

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

@clone
class User:
    """A user.

    username: the name.
    full_name: the full name.
    """
    username: str
    full_name: Option[str] = None

def update_item(item_id: int, item: Item, user: User) -> Json:
    """Update Item.

    item_id: the id.
    item: the item.
    user: the user.
    returns: them.
    """
    return JsonObject(
        {"item_id": JsonInt(item_id), "item": jsonable_encoder(item), "user": jsonable_encoder(user)},
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put("/items/{item_id}", update_item)
    return app
