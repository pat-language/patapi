"""path_operation_configuration/tutorial002: tags."""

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

def read_items() -> Json:
    """Read Items.

    returns: the answer.
    """
    return JsonArray([JsonObject({"name": JsonStr("Foo"), "price": JsonInt(42)})])

def read_users() -> Json:
    """Read Users.

    returns: the answer.
    """
    return JsonArray([JsonObject({"username": JsonStr("johndoe")})])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/items/", create_item, tags = ["items"])
    app.get("/items/", read_items, tags = ["items"])
    app.get("/users/", read_users, tags = ["users"])
    return app
