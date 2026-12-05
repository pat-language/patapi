"""request_form_models/tutorial003: two form models and a field."""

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

@clone
class Preferences:
    """A model.

    tags: its tags.
    """
    tags: list[str] = []

def create_profile(profile: Profile, preferences: Preferences, token: str) -> Json:
    """Create Profile.

    profile: the profile.
    preferences: the preferences.
    token: the token.
    returns: them.
    """
    return JsonObject(
        {"profile": jsonable_encoder(profile), "preferences": jsonable_encoder(preferences), "token": JsonStr(token)},
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post(
        "/profiles/",
        create_profile,
        params = [param("profile", source = "form"), param("preferences", source = "form"), param("token", source = "form")],
    )
    return app
