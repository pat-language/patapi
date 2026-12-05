"""path_params/tutorial003: a fixed path before a parameter."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_user_me() -> Json:
    """Read User Me.

    returns: the current user.
    """
    return JsonObject({"user_id": JsonStr("the current user")})

def read_user(user_id: str) -> Json:
    """Read User.

    user_id: the id.
    returns: it.
    """
    return JsonObject({"user_id": JsonStr(user_id)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/users/me", read_user_me)
    app.get("/users/{user_id}", read_user)
    return app
