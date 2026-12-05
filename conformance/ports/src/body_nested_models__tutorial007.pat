"""body_nested_models/tutorial007: deeply nested models."""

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

@clone
class Item:
    """A model.

    name: its name.
    description: its description.
    price: its price.
    tax: its tax.
    tags: its tags.
    images: its images.
    """
    name: str
    description: Option[str] = None
    price: float
    tax: Option[float] = None
    tags: set[str] = set()
    images: Option[list[Image]] = None

@clone
class Offer:
    """A model.

    name: its name.
    description: its description.
    price: its price.
    items: its items.
    """
    name: str
    description: Option[str] = None
    price: float
    items: list[Item]

def create_offer(offer: Offer) -> Json:
    """Create Offer (an untyped result in Python).

    offer: the offer.
    returns: it.
    """
    return jsonable_encoder(offer)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/offers/", create_offer)
    return app
