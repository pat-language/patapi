"""query_params_str_validations/tutorial015: a query parameter through a
validator (pydantic's `AfterValidator`)."""

from std.crypto import random_bytes
from patapi.app import App, param, validator
from std.json import Json, JsonNull, JsonStr, JsonObject

var data: dict[str, str] = {
    "isbn-9781529046137": "The Hitchhiker's Guide to the Galaxy",
    "imdb-tt0371724": "The Hitchhiker's Guide to the Galaxy",
    "isbn-9781439512982": "Isaac Asimov: The Complete Stories, Vol. 2",
}

def check_valid_id(id: str) -> str throws ValueError:
    """An id as given, when it names a book or a film.

    id: the id.
    returns: it.
    throws ValueError: it starts with neither "isbn-" nor "imdb-".
    """
    if not (id.starts_with("isbn-") or id.starts_with("imdb-")):
        raise ValueError("Invalid ID format, it must start with \"isbn-\" or \"imdb-\"")
    return id

def read_items(id: Option[str] = None) -> Json:
    """Read Items.

    id: the item's id; a random one when not given.
    returns: the id and the item's name (null for an unknown id).
    """
    match id:
        case Some(i):
            match data.get(i):
                case Some(name):
                    return JsonObject({"id": JsonStr(i), "name": JsonStr(name)})
                case None:
                    return JsonObject({"id": JsonStr(i), "name": JsonNull})
        case None:
            var ks = data.keys()
            var k = ks[int(random_bytes(1)[0]) % len(ks)]
            return JsonObject({"id": JsonStr(k), "name": JsonStr(data[k])})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/?id", read_items, params = [param("id", after = [validator(check_valid_id)])])
    return app
