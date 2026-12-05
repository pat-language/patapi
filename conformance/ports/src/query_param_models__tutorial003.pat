"""query_param_models/tutorial003: two query models and a parameter."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Pagination:
    """A model.

    limit: its limit.
    offset: its offset.
    """
    limit: int[ge=1] = 10
    offset: int[ge=0] = 0

@clone
class Filters:
    """A model.

    tags: its tags.
    """
    tags: list[str] = []

def read_items(pagination: Pagination, filters: Filters, search: Option[str] = None) -> Json:
    """Read Items.

    pagination: the page.
    filters: the filters.
    search: the search.
    returns: them.
    """
    var s = JsonNull
    match search:
        case Some(x):
            s = JsonStr(x)
        case None:
            pass
    return JsonObject(
        {"pagination": jsonable_encoder(pagination), "filters": jsonable_encoder(filters), "search": s.clone()},
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/?search",
        read_items,
        params = [param("pagination", source = "query"), param("filters", source = "query")],
    )
    return app
