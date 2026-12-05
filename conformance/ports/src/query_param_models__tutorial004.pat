"""query_param_models/tutorial004: an optional query model of dates."""

from std.datetime import Date
from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonInt, JsonObject

@clone
class DateRange:
    """A range of dates.

    start: the first day.
    end: the last day.
    """
    start: Date
    end: Date

def read_items(limit: int = 10, date_range: Option[DateRange] = None) -> Json:
    """Read Items.

    limit: how many.
    date_range: the range.
    returns: both.
    """
    return JsonObject({"limit": JsonInt(limit), "date_range": jsonable_encoder(date_range)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?limit", read_items, params = [param("date_range", source = "query")])
    return app
