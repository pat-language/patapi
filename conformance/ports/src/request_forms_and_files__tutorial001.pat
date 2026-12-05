"""request_forms_and_files/tutorial001: files and a form field."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def create_file(file: str, fileb: UploadFile, token: str) -> Json:
    """Create File.

    file: the first file's bytes.
    fileb: the second file.
    token: the token.
    returns: what was sent.
    """
    return JsonObject(
        {"file_size": JsonInt(file.byte_len()), "token": JsonStr(token), "fileb_content_type": JsonStr(fileb.content_type)},
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post(
        "/files/",
        create_file,
        params = [param("file", source = "file"), param("token", source = "form")],
    )
    return app
