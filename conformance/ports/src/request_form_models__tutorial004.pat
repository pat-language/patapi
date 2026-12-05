"""request_form_models/tutorial004: a form model and a file."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Profile:
    """A model.

    name: its name.
    """
    name: str

def create_profile(profile: Profile, avatar: UploadFile) -> Json:
    """Create Profile.

    profile: the profile.
    avatar: the avatar.
    returns: the profile and the file's name.
    """
    return JsonObject({"profile": jsonable_encoder(profile), "filename": JsonStr(avatar.filename)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/profiles/", create_profile, params = [param("profile", source = "form")])
    return app
