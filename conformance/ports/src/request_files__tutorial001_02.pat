"""request_files/tutorial001_02: optional files."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def create_file(file: Option[str] = None) -> Json:
    """Create File.

    file: the file's bytes.
    returns: its size, or a message.
    """
    match file:
        case Some(f):
            if f.byte_len() > 0:
                return JsonObject({"file_size": JsonInt(f.byte_len())})
        case None:
            pass
    return JsonObject({"message": JsonStr("No file sent")})

def create_upload_file(file: Option[UploadFile] = None) -> Json:
    """Create Upload File.

    file: the file.
    returns: its name, or a message.
    """
    match file:
        case Some(f):
            return JsonObject({"filename": JsonStr(f.filename)})
        case None:
            return JsonObject({"message": JsonStr("No upload file sent")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/files/", create_file, params = [param("file", source = "file")])
    app.post("/uploadfile/", create_upload_file)
    return app
