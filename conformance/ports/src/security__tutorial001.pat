"""security/tutorial001: a bearer token."""

from patapi.app import App, param
from patapi.security import OAuth2PasswordBearer
from std.json import Json, JsonStr, JsonObject

def read_items(token: str) -> Json:
    """Read Items.

    token: the bearer token.
    returns: it.
    """
    return JsonObject({"token": JsonStr(token)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var oauth2_scheme = OAuth2PasswordBearer("token")
    var app = App()
    app.get("/items/", read_items, params = [param("token", depends = [oauth2_scheme])])
    return app
