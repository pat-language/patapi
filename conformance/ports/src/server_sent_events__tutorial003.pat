"""server_sent_events/tutorial003: raw data."""

from patapi.app import App
from patapi.responses import EventSourceResponse, ServerSentEvent
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonStr

def stream_logs() -> Iterator[ServerSentEvent]:
    """Stream Logs.

    returns: the events.
    """
    for log_line in ["2025-01-01 INFO  Application started", "2025-01-01 DEBUG Connected to database", "2025-01-01 WARN  High memory usage detected"]:
        yield ServerSentEvent(raw_data = Some(log_line))

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/logs/stream", stream_logs, response_class = EventSourceResponse)
    return app
