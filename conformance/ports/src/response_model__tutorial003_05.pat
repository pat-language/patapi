"""response_model/tutorial003_05: a Response or a dict (a Response here)."""

from patapi.app import App, HTTPException, RequestValidationError, http_exception_handler, request_validation_exception_handler
from patapi.http import Request, Response
from patapi.responses import JSONResponse, HTMLResponse, PlainTextResponse, RedirectResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def get_portal(teleport: bool = false) -> Response:
    """Get Portal.

    teleport: whether to redirect.
    returns: the response.
    """
    if teleport:
        return RedirectResponse("https://www.youtube.com/watch?v=dQw4w9WgXcQ")
    return JSONResponse(JsonObject({"message": JsonStr("Here's your interdimensional portal.")}))

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/portal?teleport=false", get_portal)
    return app
