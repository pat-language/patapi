"""handling_errors/tutorial005: the errors and the body in the 422."""

from patapi.app import App, HTTPException, RequestValidationError, http_exception_handler, request_validation_exception_handler
from patapi.http import Request, Response
from patapi.responses import JSONResponse, HTMLResponse, PlainTextResponse, RedirectResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Item:
    """An item.

    title: its title.
    size: its size.
    """
    title: str
    size: int

def validation_exception_handler(request: Request, exc: RequestValidationError) -> Response:
    """The errors and the body.

    request: the request.
    exc: the errors.
    returns: a 422.
    """
    return JSONResponse(
        JsonObject({"detail": JsonArray(exc.errors.clone()), "body": exc.body.clone()}),
        422,
    )

def create_item(item: Item) -> Json:
    """Create Item (an untyped result in Python).

    item: the item.
    returns: it.
    """
    return jsonable_encoder(item)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.exception_handler(validation_exception_handler)
    app.post("/items/", create_item)
    return app
