"""request_form_models/tutorial005: an optional form model."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Profile:
    """A model.

    name: its name.
    age: its age.
    """
    name: str
    age: int

def create_profile(token: str, profile: Option[Profile] = None) -> Json:
    """Create Profile.

    token: the token.
    profile: the profile.
    returns: both.
    """
    return JsonObject({"token": JsonStr(token), "profile": jsonable_encoder(profile)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post(
        "/profiles/",
        create_profile,
        params = [param("token", source = "form"), param("profile", source = "form")],
    )
    return app
