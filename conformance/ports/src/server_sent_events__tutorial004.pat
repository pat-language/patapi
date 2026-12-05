"""server_sent_events/tutorial004: resuming after the last event's id."""

from patapi.app import App
from patapi.responses import EventSourceResponse, ServerSentEvent
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonStr

@clone
class Item:
    """An item.

    name: its name.
    price: its price.
    """
    name: str
    price: float

def items() -> list[Item]:
    """The items.

    returns: them.
    """
    return [Item("Plumbus", 32.99), Item("Portal Gun", 999.99), Item("Meeseeks Box", 49.99)]

def stream_items(last_event_id: Option[int] = None) -> Iterator[ServerSentEvent]:
    """Stream Items.

    last_event_id: the last event the client got.
    returns: the events after it.
    """
    var start = 0
    match last_event_id:
        case Some(l):
            start = l + 1
        case None:
            pass
    var i = 0
    for item in items():
        if i >= start:
            yield ServerSentEvent(data = Some(jsonable_encoder(item)), id = Some(str(i)))
        i += 1

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/stream",
        stream_items,
        headers = ["last-event-id"],
        response_class = EventSourceResponse,
    )
    return app
