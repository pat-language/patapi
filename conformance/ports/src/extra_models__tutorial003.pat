"""extra_models/tutorial003: a union response_model."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class CarItem:
    """A model.

    description: its description.
    type: its type.
    """
    description: str
    type: str = "car"

@clone
class PlaneItem:
    """A model.

    description: its description.
    type: its type.
    size: its size.
    """
    description: str
    type: str = "plane"
    size: int

@schema(union=true)
enum AnyItem:
    """A union.

    Plane: a PlaneItem.
    Car: a CarItem.
    """
    Plane(PlaneItem)
    Car(CarItem)

def read_item(item_id: str) -> Json:
    """Read Item.

    item_id: the id.
    returns: the stored item.
    """
    return JsonObject({"item1": JsonObject({"description": JsonStr("All my friends drive a low rider"), "type": JsonStr("car")}), "item2": JsonObject({"description": JsonStr("Music is my aeroplane, it's my aeroplane"), "type": JsonStr("plane"), "size": JsonInt(5)})}).get(item_id).unwrap_or(
        JsonNull,
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/items/{item_id}", read_item, response_model = type_desc(AnyItem))
    return app
