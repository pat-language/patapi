# names: jsonable_encoder
"""FastAPI's `jsonable_encoder`: any value as JSON by its type."""

from std.json import Json
from patdyn.types import parse_type_desc
from patdyn.typed import encode_box, release_box
from patdyn.dyn import jbox

def jsonable_encoder[T: Clone](x: T) -> Json:
    """A value as JSON, by its static type: a class an object of its
    fields, an Option its value or null, a list or a set an array, a
    dict an object, a unit enum variant its name.

    x: the value.
    returns: the JSON.
    """
    try:
        var ts = parse_type_desc(type_desc(x))
        var b = jbox(x.clone())
        var j = encode_box(b, ts.root, ts)
        release_box(b)
        return j
    except ValueError as e:
        # pat's own descriptions parse
        panic("jsonable_encoder: " + e.message())
