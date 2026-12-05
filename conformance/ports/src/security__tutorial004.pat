"""security/tutorial004: OAuth2 with JWT tokens (HS256, PyJWT's form) and
Argon2id password hashes (pwdlib's)."""

from std.crypto import argon2_verify, argon2id_hash, hmac_sha256, urlsafe_b64encode_nopad, urlsafe_b64decode_nopad, encode_utf8, decode_utf8, compare_digest, random_bytes
from std.datetime import datetime_now
from patapi.app import App, HTTPException, dep, param
from patapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonInt, JsonStr, JsonArray, JsonObject, json_loads, json_dumps

var SECRET_KEY = "09d25e094faa6ca2556c818166b7a9563b93f7099f6f0f4caa6cf63b88e8d3e7"
var ACCESS_TOKEN_EXPIRE_MINUTES = 30

@clone
class Token:
    """A token.

    access_token: the token.
    token_type: its type.
    """
    access_token: str
    token_type: str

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

@clone
class UserInDB:
    """A stored user (User's fields, then its own: pat has no inheritance).

    username: the name.
    email: the e-mail address.
    full_name: the full name.
    disabled: whether disabled.
    hashed_password: the password's Argon2id hash.
    """
    username: str
    email: Option[str] = None
    full_name: Option[str] = None
    disabled: Option[bool] = None
    hashed_password: str

var dummy_hash: list[str] = []

def get_dummy_hash() -> str:
    """A hash to verify against when the user is unknown (the same time
    spent either way), made once.

    returns: it.
    """
    if len(dummy_hash) == 0:
        try:
            dummy_hash.append(argon2id_hash("dummypassword", random_bytes(16)))
        except ValueError as e:
            panic("argon2id_hash: " + e.message())
    return dummy_hash[0]

def get_user(username: str) -> Option[UserInDB]:
    """A stored user.

    username: the name.
    returns: it, if stored.
    """
    if username == "johndoe":
        return Some(
            UserInDB("johndoe", Some("johndoe@example.com"), Some("John Doe"), Some(false), "$argon2id$v=19$m=65536,t=3,p=4$wagCPXjifgvUFBzq4hqe3w$CYaIb8sB+wtD+Vu/P4uod1+Qof8h+1g7bbDlBID48Rc"),
        )
    return None

def authenticate_user(username: str, password: str) -> Option[UserInDB]:
    """The user, when the password is theirs.

    username: the name.
    password: the password.
    returns: the user, or None.
    """
    match get_user(username):
        case Some(user):
            if argon2_verify(password, user.hashed_password):
                return Some(user)
            return None
        case None:
            argon2_verify(password, get_dummy_hash())
            return None

def b64(s: str) -> str:
    """Text as JWT's base64url without padding.

    s: the text.
    returns: it.
    """
    return urlsafe_b64encode_nopad(encode_utf8(s))

def create_access_token(sub: str, minutes: int) -> str:
    """A JWT (PyJWT's HS256: its sorted header, the payload as written).

    sub: the subject.
    minutes: its life.
    returns: the token.
    """
    var expire = int(datetime_now(Some(0)).timestamp()) + minutes * 60
    var signing = b64("{\"alg\":\"HS256\",\"typ\":\"JWT\"}") + "." + b64(json_dumps(JsonObject({"sub": JsonStr(sub), "exp": JsonInt(expire)}), ensure_ascii = false, separators = (",", ":")))
    return signing + "." + urlsafe_b64encode_nopad(hmac_sha256(encode_utf8(SECRET_KEY), encode_utf8(signing)))

def decode_token(token: str) -> Option[str]:
    """A JWT's subject when its signature holds and it has not expired.

    token: the token.
    returns: the subject, or None.
    """
    var parts = token.split(".")
    if len(parts) != 3:
        return None
    try:
        var sig = urlsafe_b64decode_nopad(parts[2])
        var want = hmac_sha256(encode_utf8(SECRET_KEY), encode_utf8(parts[0] + "." + parts[1]))
        if not compare_digest(sig, want):
            return None
        var payload = json_loads(decode_utf8(urlsafe_b64decode_nopad(parts[1])))
        match payload.get("exp"):
            case Some(JsonInt(exp)):
                if exp <= int(datetime_now(Some(0)).timestamp()):
                    return None
            case _:
                pass
        match payload.get("sub"):
            case Some(JsonStr(s)):
                return Some(s)
            case _:
                return None
    except ValueError:
        return None

def get_current_user(token: str) -> UserInDB throws HTTPException:
    """The token's user.

    token: the bearer token.
    returns: the user.
    throws HTTPException: 401 for a bad token or an unknown user.
    """
    match decode_token(token):
        case Some(username):
            match get_user(username):
                case Some(u):
                    return u
                case None:
                    pass
        case None:
            pass
    raise HTTPException(401, "Could not validate credentials", {"WWW-Authenticate": "Bearer"})

def get_current_active_user(current_user: UserInDB) -> UserInDB throws HTTPException:
    """The current user, active.

    current_user: the user.
    returns: it.
    throws HTTPException: 400 for a disabled user.
    """
    if current_user.disabled.unwrap_or(false):
        raise HTTPException(400, "Inactive user")
    return current_user.clone()

def login_for_access_token(form_data: OAuth2PasswordRequestForm) -> Token throws HTTPException:
    """Login For Access Token.

    form_data: the form.
    returns: the token.
    throws HTTPException: 401 for a wrong user or password.
    """
    match authenticate_user(form_data.username, form_data.password):
        case Some(user):
            return Token(create_access_token(user.username, ACCESS_TOKEN_EXPIRE_MINUTES), "bearer")
        case None:
            raise HTTPException(401, "Incorrect username or password", {"WWW-Authenticate": "Bearer"})

def read_users_me(current_user: UserInDB) -> UserInDB:
    """Read Users Me.

    current_user: the user.
    returns: it (as a User).
    """
    return current_user.clone()

def read_own_items(current_user: UserInDB) -> Json:
    """Read Own Items.

    current_user: the user.
    returns: their items.
    """
    return JsonArray(
        [JsonObject({"item_id": JsonStr("Foo"), "owner": JsonStr(current_user.username)})],
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var oauth2_scheme = OAuth2PasswordBearer("token")
    var current = dep(get_current_user, params = [param("token", depends = [oauth2_scheme])])
    var active = dep(get_current_active_user, params = [param("current_user", depends = [current])])
    var app = App()
    app.post("/token", login_for_access_token, params = [param("form_data", source = "form")])
    app.get(
        "/users/me/",
        read_users_me,
        response_model = type_desc(User),
        params = [param("current_user", depends = [active.clone()])],
    )
    app.get(
        "/users/me/items/",
        read_own_items,
        params = [param("current_user", depends = [active])],
    )
    return app
