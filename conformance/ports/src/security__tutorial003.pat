"""security/tutorial003: a password login and the current active user
(UserInDB's fields as User's then its own: pat has no inheritance)."""

from patapi.app import App, HTTPException, dep, param
from patapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonStr, JsonObject

@clone
class UserInDB:
    """A stored user.

    username: the name.
    email: the e-mail address.
    full_name: the full name.
    disabled: whether disabled.
    hashed_password: the hash.
    """
    username: str
    email: Option[str] = None
    full_name: Option[str] = None
    disabled: Option[bool] = None
    hashed_password: str

def get_user(username: str) -> Option[UserInDB]:
    """A stored user.

    username: the name.
    returns: it, if stored.
    """
    if username == "johndoe":
        return Some(
            UserInDB("johndoe", Some("johndoe@example.com"), Some("John Doe"), Some(false), "fakehashedsecret"),
        )
    if username == "alice":
        return Some(
            UserInDB("alice", Some("alice@example.com"), Some("Alice Wonderson"), Some(true), "fakehashedsecret2"),
        )
    return None

def fake_hash_password(password: str) -> str:
    """A fake hash.

    password: the password.
    returns: its hash.
    """
    return "fakehashed" + password

def get_current_user(token: str) -> UserInDB throws HTTPException:
    """The current user (the token is the user's name here).

    token: the bearer token.
    returns: the user.
    throws HTTPException: 401 for an unknown user.
    """
    match get_user(token):
        case Some(u):
            return u
        case None:
            raise HTTPException(401, "Not authenticated", {"WWW-Authenticate": "Bearer"})

def get_current_active_user(current_user: UserInDB) -> UserInDB throws HTTPException:
    """The current user, active.

    current_user: the user.
    returns: it.
    throws HTTPException: 400 for a disabled user.
    """
    if current_user.disabled.unwrap_or(false):
        raise HTTPException(400, "Inactive user")
    return current_user.clone()

def login(form_data: OAuth2PasswordRequestForm) -> Json throws HTTPException:
    """Login.

    form_data: the form.
    returns: the token.
    throws HTTPException: a wrong user or password.
    """
    match get_user(form_data.username):
        case Some(user):
            if fake_hash_password(form_data.password) != user.hashed_password:
                raise HTTPException(400, "Incorrect username or password")
            return JsonObject(
                {"access_token": JsonStr(user.username), "token_type": JsonStr("bearer")},
            )
        case None:
            raise HTTPException(400, "Incorrect username or password")

def read_users_me(current_user: UserInDB) -> Json:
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
    var current = dep(get_current_user, params = [param("token", depends = [oauth2_scheme])])
    var active = dep(get_current_active_user, params = [param("current_user", depends = [current])])
    var app = App()
    app.post("/token", login, params = [param("form_data", source = "form")])
    app.get("/users/me", read_users_me, params = [param("current_user", depends = [active])])
    return app
