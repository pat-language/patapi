"""app_testing/app_b/main: a token header, a store."""

from patapi.app import App, HTTPException, param
from patapi.http import Request
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject, json_loads

var fake_db: dict[str, Json] = {}

@clone
class Item:
    """An item.

    id: its id.
    title: its title.
    description: its description.
    """
    id: str
    title: str
    description: Option[str] = None

def db() -> dict[str, Json]:
    """The store, filled the first time.

    returns: it.
    """
    if len(fake_db) == 0:
        match JsonObject({"foo": JsonObject({"id": JsonStr("foo"), "title": JsonStr("Foo"), "description": JsonStr("There goes my hero")}), "bar": JsonObject({"id": JsonStr("bar"), "title": JsonStr("Bar"), "description": JsonStr("The bartenders")})}):
            case JsonObject(members):
                for k in members:
                    fake_db[k] = members[k].clone()
            case _:
                pass
    return fake_db

def read_main(item_id: str, x_token: str) -> Json throws HTTPException:
    """Read Main.

    item_id: the id.
    x_token: the token.
    returns: the item.
    throws HTTPException: a bad token, an unknown item.
    """
    if x_token != "coneofsilence":
        raise HTTPException(400, "Invalid X-Token header")
    var d = db()
    if not (item_id in d):
        raise HTTPException(404, "Item not found")
    return d[item_id].clone()

def create_item(item: Item, x_token: str) -> Item throws HTTPException:
    """Create Item.

    item: the item.
    x_token: the token.
    returns: it.
    throws HTTPException: a bad token, an item already there.
    """
    if x_token != "coneofsilence":
        raise HTTPException(400, "Invalid X-Token header")
    var d = db()
    if item.id in d:
        raise HTTPException(409, "Item already exists")
    fake_db[item.id] = jsonable_encoder(item)
    return item.clone()

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}", read_main, headers = ["x-token"], response_model = type_desc(Item))
    app.post("/items/", create_item, headers = ["x-token"])
    return app
