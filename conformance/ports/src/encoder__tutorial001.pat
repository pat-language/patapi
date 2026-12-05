"""encoder/tutorial001: jsonable_encoder of a model with a datetime."""

from std.datetime import DateTime
from patapi.app import App
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull

@clone
class Item:
    """An item.

    title: its title.
    timestamp: when.
    description: its description.
    """
    title: str
    timestamp: DateTime
    description: Option[str] = None

var fake_db: dict[str, Json] = {}

def update_item(id: str, item: Item) -> Json:
    """Update Item: store it as JSON.

    id: the id.
    item: the item.
    returns: null.
    """
    fake_db[id] = jsonable_encoder(item)
    return JsonNull

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put("/items/{id}", update_item)
    return app
