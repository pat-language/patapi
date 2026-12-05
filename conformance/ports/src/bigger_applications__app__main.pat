"""bigger_applications/app/main: routers with prefixes, tags,
dependencies and responses, and app-wide dependencies (the routers'
modules in one file)."""

from patapi.app import App, APIRouter, HTTPException, dep
from std.json import Json, JsonStr, JsonObject, JsonArray

def get_token_header(x_token: str) -> none throws HTTPException:
    """Check the token header.

    x_token: the header.
    throws HTTPException: a wrong token.
    """
    if x_token != "fake-super-secret-token":
        raise HTTPException(400, "X-Token header invalid")

def get_query_token(token: str) -> none throws HTTPException:
    """Check the query token.

    token: the token.
    throws HTTPException: a wrong token.
    """
    if token != "jessica":
        raise HTTPException(400, "No Jessica token provided")

def fake_items_db() -> Json:
    """The items.

    returns: them.
    """
    return JsonObject(
        {"plumbus": JsonObject({"name": JsonStr("Plumbus")}), "gun": JsonObject({"name": JsonStr("Portal Gun")})},
    )

def read_items() -> Json:
    """Read Items.

    returns: the items.
    """
    return fake_items_db()

def read_item(item_id: str) -> Json throws HTTPException:
    """Read Item.

    item_id: the id.
    returns: the item.
    throws HTTPException: an unknown item.
    """
    match fake_items_db().get(item_id):
        case Some(it):
            return JsonObject({"name": it.get("name").unwrap(), "item_id": JsonStr(item_id)})
        case None:
            raise HTTPException(404, "Item not found")

def update_item(item_id: str) -> Json throws HTTPException:
    """Update Item.

    item_id: the id.
    returns: the item.
    throws HTTPException: an item but plumbus.
    """
    if item_id != "plumbus":
        raise HTTPException(403, "You can only update the item: plumbus")
    return JsonObject({"item_id": JsonStr(item_id), "name": JsonStr("The great Plumbus")})

def read_users() -> Json:
    """Read Users.

    returns: the users.
    """
    return JsonArray(
        [JsonObject({"username": JsonStr("Rick")}), JsonObject({"username": JsonStr("Morty")})],
    )

def read_user_me() -> Json:
    """Read User Me.

    returns: the current user.
    """
    return JsonObject({"username": JsonStr("fakecurrentuser")})

def read_user(username: str) -> Json:
    """Read User.

    username: the name.
    returns: it.
    """
    return JsonObject({"username": JsonStr(username)})

def update_admin() -> Json:
    """Update Admin.

    returns: a message.
    """
    return JsonObject({"message": JsonStr("Admin getting schwifty")})

def root() -> Json:
    """Root.

    returns: a message.
    """
    return JsonObject({"message": JsonStr("Hello Bigger Applications!")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var users = APIRouter()
    users.get("/users/", read_users, tags = ["users"])
    users.get("/users/me", read_user_me, tags = ["users"])
    users.get("/users/{username}", read_user, tags = ["users"])
    var items = APIRouter(
        "/items",
        ["items"],
        [dep(get_token_header, headers = ["x-token"])],
        JsonObject({"404": JsonObject({"description": JsonStr("Not found")})}),
    )
    items.get("/", read_items)
    items.get("/{item_id}", read_item)
    items.put(
        "/{item_id}",
        update_item,
        tags = ["custom"],
        responses = JsonObject({"403": JsonObject({"description": JsonStr("Operation forbidden")})}),
    )
    var admin = APIRouter()
    admin.post("/", update_admin)
    var app = App()
    app.dependencies = [dep(get_query_token, "?token")]
    app.include_router(users)
    app.include_router(items)
    app.include_router(
        admin,
        prefix = "/admin",
        tags = ["admin"],
        dependencies = [dep(get_token_header, headers = ["x-token"])],
        responses = JsonObject({"418": JsonObject({"description": JsonStr("I'm a teapot")})}),
    )
    app.get("/", root)
    return app
