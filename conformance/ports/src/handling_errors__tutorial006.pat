"""handling_errors/tutorial006: FastAPI's handlers called from one's own."""

from patapi.app import App, HTTPException, RequestValidationError, http_exception_handler, request_validation_exception_handler
from patapi.http import Request, Response
from patapi.responses import JSONResponse, HTMLResponse, PlainTextResponse, RedirectResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def custom_http_exception_handler(request: Request, exc: HTTPException) -> Response:
    """Log, then FastAPI's answer.

    request: the request.
    exc: the error.
    returns: the answer.
    """
    print(f"OMG! An HTTP error!: {exc.message()}")
    return http_exception_handler(request, exc.clone())

def validation_exception_handler(request: Request, exc: RequestValidationError) -> Response:
    """Log, then FastAPI's answer.

    request: the request.
    exc: the errors.
    returns: the answer.
    """
    print(f"OMG! The client sent invalid data!: {exc.message()}")
    return request_validation_exception_handler(request, exc.clone())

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
    app.exception_handler(custom_http_exception_handler)
    app.exception_handler(validation_exception_handler)
    app.get("/items/{item_id}", read_item)
    return app
