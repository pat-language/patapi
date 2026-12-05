"""body_nested_models/tutorial009: a dict body with int keys."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def create_index_weights(weights: dict[int, float]) -> Json:
    """Create Index Weights.

    weights: the weights.
    returns: them.
    """
    var out: dict[str, Json] = {}
    for k in weights.keys():
        out[str(k)] = JsonFloat(weights[k])
    return JsonObject(out)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/index-weights/", create_index_weights)
    return app
