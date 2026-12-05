"""query_params/tutorial006: required, defaulted and optional query parameters."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_user_item(item_id: str, needy: str, skip: int = 0, limit: Option[int] = None) -> Json:
    """Read User Item.

    item_id: the item.
    needy: required.
    skip: a default.
    limit: optional.
    returns: the item.
    """
    return JsonObject(
        {"item_id": JsonStr(item_id), "needy": JsonStr(needy), "skip": JsonInt(skip), "limit": opt_int(limit)},
    )

def opt_int(x: Option[int] = None) -> Json:
    """An optional int as JSON.

    x: the value.
    returns: it, or null.
    """
    match x:
        case Some(n):
            return JsonInt(n)
        case None:
            return JsonNull

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}?needy&skip=0&limit", read_user_item)
    return app
