"""request_forms/tutorial001: form fields."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def login(username: str, password: str) -> Json:
    """Login.

    username: the user.
    password: the password.
    returns: the user.
    """
    return JsonObject({"username": JsonStr(username)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post(
        "/login/",
        login,
        params = [param("username", source = "form"), param("password", source = "form")],
    )
    return app
