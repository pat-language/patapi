"""query_params/tutorial003: a bool query parameter."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_item(item_id: str, q: Option[str] = None, short: bool = false) -> Json:
    """Read Item.

    item_id: the id.
    q: a query.
    short: without the description.
    returns: the item.
    """
    var out: dict[str, Json] = {"item_id": JsonStr(item_id)}
    match q:
        case Some(s):
            if len(s) > 0:
                out["q"] = JsonStr(s)
        case None:
            pass
    if not short:
        out["description"] = JsonStr("This is an amazing item that has a long description")
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}?q&short=false", read_item)
    return app
