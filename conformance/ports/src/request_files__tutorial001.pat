"""request_files/tutorial001: a file as bytes, an UploadFile."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def create_file(file: str) -> Json:
    """Create File.

    file: the file's bytes.
    returns: its size.
    """
    return JsonObject({"file_size": JsonInt(file.byte_len())})

def create_upload_file(file: UploadFile) -> Json:
    """Create Upload File.

    file: the file.
    returns: its name.
    """
    return JsonObject({"filename": JsonStr(file.filename)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/files/", create_file, params = [param("file", source = "file")])
    app.post("/uploadfile/", create_upload_file)
    return app
