"""cors/tutorial001: CORS with credentials, any method and header."""

from patapi.app import App, Cors
from std.json import Json, JsonStr, JsonObject

def main() -> Json:
    """Main.

    returns: the greeting.
    """
    return JsonObject({"message": JsonStr("Hello World")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.use_cors(
        Cors(["http://localhost.tiangolo.com", "https://localhost.tiangolo.com", "http://localhost", "http://localhost:8080"], ["*"], ["*"], true),
    )
    app.get("/", main)
    return app
