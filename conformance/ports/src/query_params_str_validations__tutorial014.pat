"""query_params_str_validations/tutorial014: a parameter left out of OpenAPI."""

from patapi.app import App, param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items(hidden_query: Option[str] = None) -> Json:
    """Read Items.

    hidden_query: the hidden query.
    returns: it, or "Not found".
    """
    match hidden_query:
        case Some(s):
            if len(s) > 0:
                return JsonObject({"hidden_query": JsonStr(s)})
        case None:
            pass
    return JsonObject({"hidden_query": JsonStr("Not found")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/?hidden_query",
        read_items,
        params = [param("hidden_query", include_in_schema = false)],
    )
    return app
