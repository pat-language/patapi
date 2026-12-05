"""metadata/tutorial004: the tags' metadata."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def get_users() -> Json:
    """Get Users.

    returns: the answer.
    """
    return JsonArray([JsonObject({"name": JsonStr("Harry")}), JsonObject({"name": JsonStr("Ron")})])

def get_items() -> Json:
    """Get Items.

    returns: the answer.
    """
    return JsonArray(
        [JsonObject({"name": JsonStr("wand")}), JsonObject({"name": JsonStr("flying broom")})],
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.openapi_tags = JsonArray(
        [JsonObject({"name": JsonStr("users"), "description": JsonStr("Operations with users. The **login** logic is also here.")}), JsonObject({"name": JsonStr("items"), "description": JsonStr("Manage items. So _fancy_ they have their own docs."), "externalDocs": JsonObject({"description": JsonStr("Items external docs"), "url": JsonStr("https://fastapi.tiangolo.com/")})})],
    )
    app.get("/users/", get_users, tags = ["users"])
    app.get("/items/", get_items, tags = ["items"])
    return app
