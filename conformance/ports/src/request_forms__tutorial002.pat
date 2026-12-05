"""request_forms/tutorial002: a form flag with a default."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def update_preferences(subscribe: bool = false) -> Json:
    """Update Preferences.

    subscribe: whether to subscribe.
    returns: it.
    """
    return JsonObject({"subscribe": JsonBool(subscribe)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/preferences/", update_preferences, params = [param("subscribe", source = "form")])
    return app
