"""dependencies/tutorial006: dependencies in the route (their results unused)."""

from patapi.app import App, HTTPException, dep
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def verify_token(x_token: str) -> none throws HTTPException:
    """Check the token.

    x_token: the header.
    throws HTTPException: a wrong token.
    """
    if x_token != "fake-super-secret-token":
        raise HTTPException(400, "X-Token header invalid")

def verify_key(x_key: str) -> str throws HTTPException:
    """Check the key.

    x_key: the header.
    returns: it.
    throws HTTPException: a wrong key.
    """
    if x_key != "fake-super-secret-key":
        raise HTTPException(400, "X-Key header invalid")
    return x_key

def read_items() -> Json:
    """Read Items.

    returns: the items.
    """
    return JsonArray([JsonObject({"item": JsonStr("Foo")}), JsonObject({"item": JsonStr("Bar")})])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/",
        read_items,
        dependencies = [dep(verify_token, headers = ["x-token"]), dep(verify_key, headers = ["x-key"])],
    )
    return app
