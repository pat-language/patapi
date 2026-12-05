"""stream_json_lines/tutorial001: JSON Lines from generators."""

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

def stream_items() -> Iterator[Item]:
    """Stream Items.

    returns: the items.
    """
    for it in items():
        yield it.clone()

def stream_items_no_async() -> Iterator[Item]:
    """Stream Items No Async.

    returns: the items.
    """
    for it in items():
        yield it.clone()

def stream_items_no_annotation() -> Iterator[Json]:
    """Stream Items No Annotation.

    returns: the items.
    """
    for it in items():
        yield jsonable_encoder(it)

def stream_items_no_async_no_annotation() -> Iterator[Json]:
    """Stream Items No Async No Annotation.

    returns: the items.
    """
    for it in items():
        yield jsonable_encoder(it)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/stream", stream_items)
    app.get("/items/stream-no-async", stream_items_no_async)
    app.get("/items/stream-no-annotation", stream_items_no_annotation)
    app.get("/items/stream-no-async-no-annotation", stream_items_no_async_no_annotation)
    return app
