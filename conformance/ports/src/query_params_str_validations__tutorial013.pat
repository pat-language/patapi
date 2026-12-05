"""query_params_str_validations/tutorial013: an untyped list."""

from patapi.app import App, HTTPException, param
from patapi.http import Request
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject, json_loads

def read_items(q: list[Json] = []) -> Json:
    """Read Items.

    q: the values.
    returns: them.
    """
    return JsonObject({"q": JsonArray(q.clone())})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?q", read_items)
    return app
