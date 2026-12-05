"""handling_errors/tutorial004: plain-text answers to HTTP and validation errors."""

from patapi.app import App, HTTPException, RequestValidationError, http_exception_handler, request_validation_exception_handler
from patapi.http import Request, Response
from patapi.responses import JSONResponse, HTMLResponse, PlainTextResponse, RedirectResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def py_repr(j: Json) -> str:
    """A JSON scalar or array as Python prints it in a tuple.

    j: the value.
    returns: the text.
    """
    match j:
        case JsonStr(s):
            return "'" + s + "'"
        case JsonInt(i):
            return str(i)
        case JsonArray(xs):
            var parts: list[str] = []
            for x in xs:
                parts.append(py_repr(x))
            return "(" + ", ".join(parts) + ("," if len(parts) == 1 else "") + ")"
        case _:
            return "?"

def http_handler(request: Request, exc: HTTPException) -> Response:
    """HTTP errors as plain text.

    request: the request.
    exc: the error.
    returns: the answer.
    """
    return PlainTextResponse(exc.detail, exc.status)

def validation_exception_handler(request: Request, exc: RequestValidationError) -> Response:
    """Validation errors as plain text.

    request: the request.
    exc: the errors.
    returns: a 400.
    """
    var message = "Validation errors:"
    for error in exc.errors:
        var loc = py_repr(error.get("loc").unwrap_or(JsonNull))
        var msg = ""
        match error.get("msg"):
            case Some(JsonStr(m)):
                msg = m
            case _:
                pass
        message += "\nField: " + loc + ", Error: " + msg
    return PlainTextResponse(message, 400)

def read_item(item_id: int) -> Json throws HTTPException:
    """Read Item.

    item_id: the id.
    returns: it.
    throws HTTPException: for 3.
    """
    if item_id == 3:
        raise HTTPException(418, "Nope! I don't like 3.")
    return JsonObject({"item_id": JsonInt(item_id)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.exception_handler(http_handler)
    app.exception_handler(validation_exception_handler)
    app.get("/items/{item_id}", read_item)
    return app
