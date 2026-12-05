"""response_model/tutorial002: the input model returned."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject
from patdyn.rich import HttpUrl, EmailStr, UUID

@clone
class UserIn:
    """A model.

    username: its username.
    password: its password.
    email: its email.
    full_name: its full_name.
    """
    username: str
    password: str
    email: EmailStr
    full_name: Option[str] = None

def create_user(user: UserIn) -> UserIn:
    """Create User.

    user: the user.
    returns: it.
    """
    return user.clone()

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/user/", create_user)
    return app
