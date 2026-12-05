"""cookie_param_models/tutorial002: extra cookies forbidden."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
@schema(extra="forbid")
class Cookies:
    """A model.

    session_id: its session_id.
    fatebook_tracker: its fatebook_tracker.
    googall_tracker: its googall_tracker.
    """
    session_id: str
    fatebook_tracker: Option[str] = None
    googall_tracker: Option[str] = None

def read_items(cookies: Cookies) -> Json:
    """Read Items.

    cookies: the cookies.
    returns: it.
    """
    return jsonable_encoder(cookies)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, params = [param("cookies", source = "cookie")])
    return app
