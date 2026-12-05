"""handling_errors/tutorial003: a handler of one's own exception."""

from patapi.app import App, HTTPException, RequestValidationError, http_exception_handler, request_validation_exception_handler
from patapi.http import Request, Response
from patapi.responses import JSONResponse, HTMLResponse, PlainTextResponse, RedirectResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class UnicornException:
    """A unicorn's error.

    name: the unicorn.
    """
    name: str

    @trait(Error)
    def message(self) -> str:
        """The message.

        returns: the name.
        """
        return self.name

def unicorn_exception_handler(request: Request, exc: UnicornException) -> Response:
    """Answer a unicorn's error.

    request: the request.
    exc: the error.
    returns: a 418.
    """
    return JSONResponse(
        JsonObject({"message": JsonStr(f"Oops! {exc.name} did something. There goes a rainbow...")}),
        418,
    )

def read_unicorn(name: str) -> Json throws UnicornException:
    """Read Unicorn.

    name: the name.
    returns: it.
    throws UnicornException: for yolo.
    """
    if name == "yolo":
        raise UnicornException(name)
    return JsonObject({"unicorn_name": JsonStr(name)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.exception_handler(unicorn_exception_handler)
    app.get("/unicorns/{name}", read_unicorn)
    return app
