"""query_params/tutorial001: query parameters with defaults."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_item(skip: int = 0, limit: int = 10) -> Json:
    """Read Item.

    skip: how many to skip.
    limit: how many at most.
    returns: the items.
    """
    var db = ["Foo", "Bar", "Baz"]
    var out: list[Json] = []
    var i = skip
    if i < 0:
        i = 0
    while i < len(db) and i < skip + limit:
        out.append(JsonObject({"item_name": JsonStr(db[i])}))
        i += 1
    return JsonArray(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?skip=0&limit=10", read_item)
    return app
