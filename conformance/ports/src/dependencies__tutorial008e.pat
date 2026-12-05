"""dependencies/tutorial008e: a dependency with cleanup (here: none to see)."""

from patapi.app import App, HTTPException, dep
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

class Username:
    """The current user's name.

    name: it.
    """
    name: str

def get_username() -> Username:
    """The user.

    returns: Rick.
    """
    return Username("Rick")

def get_user_me(username: Username) -> Json:
    """Get User Me.

    username: the dependency.
    returns: the name.
    """
    return JsonStr(username.name)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.provide(dep(get_username))
    app.get("/users/me", get_user_me)
    return app
