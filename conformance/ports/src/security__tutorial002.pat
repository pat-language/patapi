"""security/tutorial002: the current user from the token."""

from patapi.app import App, dep, param
from patapi.security import OAuth2PasswordBearer
from patapi.encoders import jsonable_encoder
from std.json import Json

@clone
class User:
    """A user.

    username: the name.
    email: the e-mail address.
    full_name: the full name.
    disabled: whether disabled.
    """
    username: str
    email: Option[str] = None
    full_name: Option[str] = None
    disabled: Option[bool] = None

def fake_decode_token(token: str) -> User:
    """A fake decoding.

    token: the token.
    returns: a user.
    """
    return User(token + "fakedecoded", Some("john@example.com"), Some("John Doe"), None)

def get_current_user(token: str) -> User:
    """The current user.

    token: the bearer token.
    returns: the user.
    """
    return fake_decode_token(token)

def read_users_me(current_user: User) -> Json:
    """Read Users Me.

    current_user: the user.
    returns: it.
    """
    return jsonable_encoder(current_user)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var oauth2_scheme = OAuth2PasswordBearer("token")
    var app = App()
    app.get(
        "/users/me",
        read_users_me,
        params = [param("current_user", depends = [dep(get_current_user, params = [param("token", depends = [oauth2_scheme])])])],
    )
    return app
