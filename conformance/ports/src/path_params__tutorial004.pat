"""path_params/tutorial004: a path parameter holding a path."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def read_file(file_path: str) -> Json:
    """Read File.

    file_path: the path.
    returns: it.
    """
    return JsonObject({"file_path": JsonStr(file_path)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/files/{file_path:path}", read_file)
    return app
