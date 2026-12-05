"""server_sent_events/tutorial001: server-sent events from generators."""

from patapi.app import App
from patapi.responses import EventSourceResponse, ServerSentEvent
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonStr

@clone
class Item:
    """An item.

    name: its name.
    description: its description.
    """
    name: str
    description: Option[str]

def items() -> list[Item]:
    """The items.

    returns: them.
    """
    return [
        Item("Plumbus", Some("A multi-purpose household device.")),
        Item("Portal Gun", Some("A portal opening device.")),
        Item("Meeseeks Box", Some("A box that summons a Meeseeks.")),
    ]

def sse_items() -> Iterator[Item]:
    """Sse Items.

    returns: the items.
    """
    for it in items():
        yield it.clone()

def sse_items_no_async() -> Iterator[Item]:
    """Sse Items No Async.

    returns: the items.
    """
    for it in items():
        yield it.clone()

def sse_items_no_annotation() -> Iterator[Json]:
    """Sse Items No Annotation.

    returns: the items.
    """
    for it in items():
        yield jsonable_encoder(it)

def sse_items_no_async_no_annotation() -> Iterator[Json]:
    """Sse Items No Async No Annotation.

    returns: the items.
    """
    for it in items():
        yield jsonable_encoder(it)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/stream", sse_items, response_class = EventSourceResponse)
    app.get("/items/stream-no-async", sse_items_no_async, response_class = EventSourceResponse)
    app.get(
        "/items/stream-no-annotation",
        sse_items_no_annotation,
        response_class = EventSourceResponse,
    )
    app.get(
        "/items/stream-no-async-no-annotation",
        sse_items_no_async_no_annotation,
        response_class = EventSourceResponse,
    )
    return app
