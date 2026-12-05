"""extra_data_types/tutorial001: a UUID, datetimes, a timedelta, a time."""

from std.datetime import DateTime, Time, TimeDelta
from patapi.app import App
from std.json import Json, JsonNull, JsonStr, JsonFloat, JsonObject
from patdyn.rich import UUID

def read_items(
    item_id: UUID,
    start_datetime: DateTime,
    end_datetime: DateTime,
    process_after: TimeDelta,
    repeat_at: Option[Time] = None,
) -> Json:
    """Read Items (the result as Python's jsonable_encoder writes a dict:
    datetimes by isoformat, timedeltas as seconds).

    item_id: the id.
    start_datetime: the start.
    end_datetime: the end.
    process_after: the delay.
    repeat_at: when to repeat.
    returns: the times computed.
    """
    var start_process = start_datetime + process_after
    var duration = end_datetime - start_process
    var repeat = JsonNull
    match repeat_at:
        case Some(t):
            repeat = JsonStr(t.isoformat())
        case None:
            pass
    return JsonObject(
        {"item_id": JsonStr(item_id.hex), "start_datetime": JsonStr(start_datetime.isoformat()), "end_datetime": JsonStr(end_datetime.isoformat()), "process_after": JsonFloat(process_after.total_seconds()), "repeat_at": repeat.clone(), "start_process": JsonStr(start_process.isoformat()), "duration": JsonFloat(duration.total_seconds())},
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put("/items/{item_id}", read_items)
    return app
