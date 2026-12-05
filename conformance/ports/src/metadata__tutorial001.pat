"""metadata/tutorial001: the API's metadata."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_items() -> Json:
    """Read Items.

    returns: the answer.
    """
    return JsonArray([JsonObject({"name": JsonStr("Katana")})])

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.title = "ChimichangApp"
    app.description = "\nChimichangApp API helps you do awesome stuff. 🚀\n\n## Items\n\nYou can **read items**.\n\n## Users\n\nYou will be able to:\n\n* **Create users** (_not implemented_).\n* **Read users** (_not implemented_).\n"
    app.summary = "Deadpool's favorite app. Nuff said."
    app.version = "0.0.1"
    app.terms_of_service = "http://example.com/terms/"
    app.contact = JsonObject(
        {"name": JsonStr("Deadpoolio the Amazing"), "url": JsonStr("http://x-force.example.com/contact/"), "email": JsonStr("dp@x-force.example.com")},
    )
    app.license_info = JsonObject(
        {"name": JsonStr("Apache 2.0"), "url": JsonStr("https://www.apache.org/licenses/LICENSE-2.0.html")},
    )
    app.get("/items/", read_items)
    return app
