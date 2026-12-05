"""header_param_models/tutorial003: header names as written."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class CommonHeaders:
    """A model.

    host: its host.
    save_data: its save_data.
    if_modified_since: its if_modified_since.
    traceparent: its traceparent.
    x_tag: its x_tag.
    """
    host: str
    save_data: bool
    if_modified_since: Option[str] = None
    traceparent: Option[str] = None
    x_tag: list[str] = []

def read_items(headers: CommonHeaders) -> Json:
    """Read Items.

    headers: the headers.
    returns: it.
    """
    return jsonable_encoder(headers)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/",
        read_items,
        params = [param("headers", source = "header", convert_underscores = false)],
    )
    return app
