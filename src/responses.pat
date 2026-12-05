# names: JSONResponse HTMLResponse PlainTextResponse RedirectResponse ServerSentEvent format_sse_event EventSourceResponse
"""FastAPI's response classes (`fastapi.responses`), as functions that
make a `Response`: a handler that returns one answers with it as it is.

    def get_portal(teleport: bool = false) -> Response:
        if teleport:
            return RedirectResponse("https://example.com/")
        return JSONResponse(JsonObject({"message": JsonStr("Here's your portal.")}))
"""

from http import Response
from std.json import Json, json_dumps

def JSONResponse(content: Json, status_code: int = 200, headers: dict[str, str] = {}) -> Response:
    """A JSON response.

    content: the value.
    status_code: the status.
    headers: further headers.
    returns: the response.
    """
    return Response(
        status_code,
        json_dumps(content, ensure_ascii = false, separators = (",", ":")),
        "application/json",
        headers.clone(),
    )

def HTMLResponse(content: str, status_code: int = 200, headers: dict[str, str] = {}) -> Response:
    """An HTML response.

    content: the page.
    status_code: the status.
    headers: further headers.
    returns: the response.
    """
    return Response(status_code, content, "text/html; charset=utf-8", headers.clone())

def PlainTextResponse(
    content: str,
    status_code: int = 200,
    headers: dict[str, str] = {},
) -> Response:
    """A plain-text response.

    content: the text.
    status_code: the status.
    headers: further headers.
    returns: the response.
    """
    return Response(status_code, content, "text/plain; charset=utf-8", headers.clone())

def RedirectResponse(url: str, status_code: int = 307, headers: dict[str, str] = {}) -> Response:
    """A redirect (Starlette's: 307 by default, an empty body).

    url: where to.
    status_code: the status.
    headers: further headers.
    returns: the response.
    """
    var h = headers.clone()
    h["location"] = url
    return Response(status_code, "", "", h)

# the media type of a stream of server-sent events: a route's
# `response_class = EventSourceResponse` (FastAPI's)
var EventSourceResponse = "text/event-stream"

@clone
class ServerSentEvent:
    """One server-sent event (FastAPI's `ServerSentEvent`), an item a
    stream route's generator yields.

    data: the data, as JSON (`data: <json>`).
    raw_data: the data as it is (`data: <text>`), instead of `data`.
    event: the event's type.
    id: the event's id.
    retry: the reconnection delay, in milliseconds.
    comment: a comment (`: <text>`).
    """
    data: Option[Json] = None
    raw_data: Option[str] = None
    event: Option[str] = None
    id: Option[str] = None
    retry: Option[int] = None
    comment: Option[str] = None

def sse_lines(value: str) -> list[str]:
    """A text's lines as SSE splits them (`\n`, `\r\n`, `\r`).

    value: the text.
    returns: the lines.
    """
    return value.replace("\r\n", "\n").replace("\r", "\n").split("\n")

def format_sse_event(e: ServerSentEvent) -> str:
    """An event's text on the wire (FastAPI's `format_sse_event`): the
    comment, the event, the data lines, the id, the retry, then a blank
    line.

    e: the event.
    returns: the text.
    """
    var lines: list[str] = []
    match e.comment:
        case Some(c):
            for l in sse_lines(c):
                lines.append(": " + l)
        case None:
            pass
    match e.event:
        case Some(v):
            lines.append("event: " + v)
        case None:
            pass
    var data: Option[str] = None
    match e.raw_data:
        case Some(r):
            data = Some(r)
        case None:
            match e.data:
                case Some(j):
                    data = Some(json_dumps(j, ensure_ascii = false, separators = (",", ":")))
                case None:
                    pass
    match data:
        case Some(d):
            for l in sse_lines(d):
                lines.append("data: " + l)
        case None:
            pass
    match e.id:
        case Some(i):
            lines.append("id: " + i)
        case None:
            pass
    match e.retry:
        case Some(r):
            lines.append("retry: " + str(r))
        case None:
            pass
    lines.append("")
    lines.append("")
    return "\n".join(lines)
