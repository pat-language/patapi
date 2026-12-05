"""extra_models/tutorial002: input, output and stored models (a base model's fields first: pat has no inheritance)."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject
from patdyn.rich import HttpUrl, EmailStr, UUID

@clone
class UserIn:
    """A model.

    username: its username.
    email: its email.
    full_name: its full_name.
    password: its password.
    """
    username: str
    email: EmailStr
    full_name: Option[str] = None
    password: str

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

@clone
class UserInDB:
    """A model.

    username: its username.
    hashed_password: its hashed_password.
    email: its email.
    full_name: its full_name.
    """
    username: str
    hashed_password: str
    email: EmailStr
    full_name: Option[str] = None

def fake_password_hasher(raw_password: str) -> str:
    """The fake hash.

    raw_password: the password.
    returns: its hash.
    """
    return "supersecret" + raw_password

def fake_save_user(user_in: UserIn) -> UserInDB:
    """Save a user (not really).

    user_in: the user.
    returns: the stored form.
    """
    var hashed_password = fake_password_hasher(user_in.password)
    var user_in_db = UserInDB(
        user_in.username,
        hashed_password,
        user_in.email.clone(),
        user_in.full_name,
    )
    print("User saved! ..not really")
    return user_in_db

def create_user(user_in: UserIn) -> UserInDB:
    """Create User.

    user_in: the user.
    returns: the stored form.
    """
    return fake_save_user(user_in)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/user/", create_user, response_model = type_desc(UserOut))
    return app
