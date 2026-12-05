"""query_param_models/tutorial002: extra query parameters forbidden."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
@schema(extra="forbid")
class FilterParams:
    """A model.

    limit: its limit.
    offset: its offset.
    order_by: its order_by.
    tags: its tags.
    """
    limit: int[gt=0, le=100] = 100
    offset: int[ge=0] = 0
    order_by: str[literal=["created_at", "updated_at"]] = "created_at"
    tags: list[str] = []

def read_items(filter_query: FilterParams) -> Json:
    """Read Items.

    filter_query: the filters.
    returns: it.
    """
    return jsonable_encoder(filter_query)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/", read_items, params = [param("filter_query", source = "query")])
    return app
