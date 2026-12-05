"""response_model/tutorial003: an output model filters the input one."""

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

@clone
class UserOut:
    """A model.

    username: its username.
    email: its email.
    full_name: its full_name.
    """
    username: str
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
    app.post("/user/", create_user, response_model = type_desc(UserOut))
    return app
