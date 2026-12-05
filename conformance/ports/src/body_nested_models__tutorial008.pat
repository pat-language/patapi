"""body_nested_models/tutorial008: a list body."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject
from patdyn.rich import HttpUrl, EmailStr, UUID

@clone
class Image:
    """A model.

    url: its url.
    name: its name.
    """
    url: HttpUrl
    name: str

def create_multiple_images(images: list[Image]) -> Json:
    """Create Multiple Images (an untyped result in Python).

    images: the images.
    returns: them.
    """
    return jsonable_encoder(images)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/images/multiple/", create_multiple_images)
    return app
