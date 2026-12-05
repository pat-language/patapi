"""response_model/tutorial003_03: a redirect result."""

from patapi.app import App, HTTPException, RequestValidationError, http_exception_handler, request_validation_exception_handler
from patapi.http import Request, Response
from patapi.responses import JSONResponse, HTMLResponse, PlainTextResponse, RedirectResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def get_teleport() -> Response:
    """Get Teleport.

    returns: the redirect.
    """
    return RedirectResponse("https://www.youtube.com/watch?v=dQw4w9WgXcQ")

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/teleport", get_teleport)
    return app
