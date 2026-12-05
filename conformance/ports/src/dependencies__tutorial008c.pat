"""dependencies/tutorial008c: a dependency with yield swallows the handler's error."""

from patapi.app import App, HTTPException, dep, param
from std.json import Json, JsonStr

class InternalError:
    """An internal error.

    what: what happened.
    """
    what: str

    @trait(Error)
    def message(self) -> str:
        """The message.

        returns: it.
        """
        return self.what

def get_username() -> Iterator[str] throws InternalError:
    """The user; an internal error swallows the handler's error.

    returns: the user.
    throws InternalError: never (it swallows them).
    """
    try:
        yield "Rick"
    except InternalError as e:
        print("Oops, we didn't raise again, Britney 😱")

def get_item(item_id: str, username: str) -> Json throws HTTPException, InternalError:
    """Get Item.

    item_id: the id.
    username: the user.
    returns: the item's id.
    throws HTTPException: an item but plumbus.
    throws InternalError: the portal gun.
    """
    if item_id == "portal-gun":
        raise InternalError("The portal gun is too dangerous to be owned by " + username)
    if item_id != "plumbus":
        raise HTTPException(404, "Item not found, there's only a plumbus here")
    return JsonStr(item_id)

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
