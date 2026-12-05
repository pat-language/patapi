"""server_sent_events/tutorial002: events with ids, types, retries and a comment."""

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

def stream_items() -> Iterator[ServerSentEvent]:
    """Stream Items.

    returns: the events.
    """
    yield ServerSentEvent(comment = Some("stream of item updates"))
    var i = 0
    for item in items():
        yield ServerSentEvent(data = Some(jsonable_encoder(item)), event = Some("item_update"), id = Some(str(i + 1)), retry = Some(5000))
        i += 1

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/stream", stream_items, response_class = EventSourceResponse)
    return app
