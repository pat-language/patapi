"""server_sent_events/tutorial005: a chat's tokens."""

from patapi.app import App
from patapi.responses import EventSourceResponse, ServerSentEvent
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonStr

@clone
class Prompt:
    """A prompt.

    text: its text.
    """
    text: str

def stream_chat(prompt: Prompt) -> Iterator[ServerSentEvent]:
    """Stream Chat.

    prompt: the prompt.
    returns: the tokens, then done.
    """
    for word in prompt.text.split(" "):
        if word != "":
            yield ServerSentEvent(data = Some(JsonStr(word)), event = Some("token"))
    yield ServerSentEvent(raw_data = Some("[DONE]"), event = Some("done"))

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/chat/stream", stream_chat, response_class = EventSourceResponse)
    return app
