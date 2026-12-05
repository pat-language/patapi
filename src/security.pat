# names: OAuth2PasswordBearer OAuth2PasswordRequestForm oauth2_bearer_token
"""FastAPI's security utilities (`fastapi.security`): OAuth2's password
flow.

    var oauth2_scheme = OAuth2PasswordBearer("token")

    def read_items(token: str) -> Json:
        ...

    app.get("/items/", read_items, params = [param("token", depends = [oauth2_scheme])])
"""

from app import HTTPException, Dep, dep, param
from std.json import Json, JsonNull, JsonStr, JsonObject

@clone
class OAuth2PasswordRequestForm:
    """OAuth2's password request form (FastAPI's): a login's form fields
    (`param("form_data", source = "form")`).

    grant_type: "password" when given.
    username: the user.
    password: the password.
    scope: the scopes, space-separated.
    client_id: the client's id.
    client_secret: the client's secret.
    """
    grant_type: Option[str[pattern="^password$"]] = None
    username: str
    password: str
    scope: str = ""
    client_id: Option[str] = None
    client_secret: Option[str] = None

def oauth2_bearer_token(authorization: Option[str] = None) -> str throws HTTPException:
    """The bearer token of a request's Authorization header (FastAPI's
    `OAuth2PasswordBearer`): 401 without one.

    authorization: the header.
    returns: the token.
    throws HTTPException: 401 "Not authenticated" (`WWW-Authenticate:
        Bearer`) when there is no bearer token.
    """
    match authorization:
        case Some(a):
            var sp = a.find(" ")
            var scheme = a if sp < 0 else a.byte_slice(0, sp)
            var token = "" if sp < 0 else a.byte_slice(sp + 1, a.byte_len())
            if scheme.lower() == "bearer":
                return token
        case None:
            pass
    raise HTTPException(401, "Not authenticated", {"WWW-Authenticate": "Bearer"})

def OAuth2PasswordBearer(token_url: str) -> Dep:
    """OAuth2's password flow with a bearer token (FastAPI's): a
    dependency giving the request's token, and the security scheme
    OpenAPI lists.

    token_url: where a client gets a token (the login route's path).
    returns: the dependency.
    """
    var d = dep(
        oauth2_bearer_token,
        headers = ["authorization"],
        params = [param("authorization", include_in_schema = false)],
    )
    d.security = JsonObject(
        {"OAuth2PasswordBearer": JsonObject({"type": JsonStr("oauth2"), "flows": JsonObject({"password": JsonObject({"scopes": JsonObject({}), "tokenUrl": JsonStr(token_url)})})})},
    )
    return d
