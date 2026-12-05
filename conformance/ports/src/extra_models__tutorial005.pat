"""extra_models/tutorial005: a dict response_model."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject
from patdyn.rich import HttpUrl, EmailStr, UUID

def read_keyword_weights() -> Json:
    """Read Keyword Weights.

    returns: the weights.
    """
    return JsonObject({"foo": JsonFloat(2.3), "bar": JsonFloat(3.4)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    var weights: dict[str, float] = {}
    app.get("/keyword-weights/", read_keyword_weights, response_model = type_desc(weights))
    return app
