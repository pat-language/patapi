"""request_form_models/tutorial002: extra form fields forbidden."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
@schema(extra="forbid")
class FormData:
    """A model.

    username: its username.
    password: its password.
    """
    username: str
    password: str

def login(data: FormData) -> Json:
    """Login.

    data: the form.
    returns: it.
    """
    return jsonable_encoder(data)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/login/", login, params = [param("data", source = "form")])
    return app
