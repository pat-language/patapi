"""cookie_param_models/tutorial003: an optional cookie model."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Preferences:
    """A model.

    theme: its theme.
    locale: its locale.
    """
    theme: str
    locale: str

def read_items(preferences: Option[Preferences] = None) -> Json:
    """Read Items.

    preferences: the preferences.
    returns: it.
    """
    return jsonable_encoder(preferences)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, params = [param("preferences", source = "cookie")])
    return app
