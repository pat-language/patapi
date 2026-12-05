"""request_files/tutorial003: several files with descriptions."""

from patapi.app import App, param
from patapi.http import UploadFile, Response
from patapi.responses import HTMLResponse
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

def create_files(files: list[str][description="Multiple files as bytes"]) -> Json:
    """Create Files.

    files: the files' bytes.
    returns: their sizes.
    """
    return JsonObject({"file_sizes": JsonArray([JsonInt(f.byte_len()) for f in files])})

def create_upload_files(
    files: list[UploadFile][description="Multiple files as UploadFile"],
) -> Json:
    """Create Upload Files.

    files: the files.
    returns: their names.
    """
    return JsonObject({"filenames": JsonArray([JsonStr(f.filename) for f in files])})

def main() -> Response:
    """Main.

    returns: the upload page.
    """
    return HTMLResponse(
        "\n<body>\n<form action=\"/files/\" enctype=\"multipart/form-data\" method=\"post\">\n<input name=\"files\" type=\"file\" multiple>\n<input type=\"submit\">\n</form>\n<form action=\"/uploadfiles/\" enctype=\"multipart/form-data\" method=\"post\">\n<input name=\"files\" type=\"file\" multiple>\n<input type=\"submit\">\n</form>\n</body>\n    ",
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/files/", create_files, params = [param("files", source = "file")])
    app.post("/uploadfiles/", create_upload_files)
    app.get("/", main)
    return app
