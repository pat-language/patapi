"""header_param_models/tutorial004: an optional header model."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class ClientHeaders:
    """A model.

    x_client_name: its x_client_name.
    x_client_version: its x_client_version.
    """
    x_client_name: str
    x_client_version: str

def read_items(client: Option[ClientHeaders] = None) -> Json:
    """Read Items.

    client: the client.
    returns: it.
    """
    return jsonable_encoder(client)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, params = [param("client", source = "header")])
    return app
