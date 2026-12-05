"""dependencies/tutorial008b: a dependency with yield turns the handler's error into an HTTP one."""

from patapi.app import App, HTTPException, dep, param
from std.json import Json, JsonStr, JsonObject

class OwnerError:
    """The item's owner is not the user.

    who: the user.
    """
    who: str

    @trait(Error)
    def message(self) -> str:
        """The message.

        returns: the user.
        """
        return self.who

def get_username() -> Iterator[str] throws HTTPException:
    """The user, then an owner error as an HTTP 400.

    returns: the user.
    throws HTTPException: an owner error.
    """
    try:
        yield "Rick"
    except OwnerError as e:
        raise HTTPException(400, "Owner error: " + e.message())

def get_item(item_id: str, username: str) -> Json throws HTTPException, OwnerError:
    """Get Item.

    item_id: the id.
    username: the user.
    returns: the item.
    throws HTTPException: an unknown item.
    throws OwnerError: an item of another owner.
    """
    var data = JsonObject(
        {"plumbus": JsonObject({"description": JsonStr("Freshly pickled plumbus"), "owner": JsonStr("Morty")}), "portal-gun": JsonObject({"description": JsonStr("Gun to create portals"), "owner": JsonStr("Rick")})},
    )
    match data.get(item_id):
        case Some(item):
            match item.get("owner"):
                case Some(JsonStr(o)):
                    if o != username:
                        raise OwnerError(username)
                case _:
                    pass
            return item.clone()
        case None:
            raise HTTPException(404, "Item not found")

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get(
        "/items/{item_id}",
        get_item,
        params = [param("username", depends = [dep(get_username)])],
    )
    return app
