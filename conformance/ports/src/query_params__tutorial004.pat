"""query_params/tutorial004: path and query parameters together."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_user_item(user_id: int, item_id: str, q: Option[str] = None, short: bool = false) -> Json:
    """Read User Item.

    user_id: the user.
    item_id: the item.
    q: a query.
    short: without the description.
    returns: the item.
    """
    var out: dict[str, Json] = {"item_id": JsonStr(item_id), "owner_id": JsonInt(user_id)}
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
    app.get("/users/{user_id}/items/{item_id}?q&short=false", read_user_item)
    return app
