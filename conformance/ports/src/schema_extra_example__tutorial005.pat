"""schema_extra_example/tutorial005: a body's named examples (OpenAPI's)."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Item:
    """An item.

    name: its name.
    description: its description.
    price: its price.
    tax: its tax.
    """
    name: str
    description: Option[str] = None
    price: float
    tax: Option[float] = None

def update_item(item_id: int, item: Item) -> Json:
    """Update Item.

    item_id: the id.
    item: the item.
    returns: both.
    """
    return JsonObject({"item_id": JsonInt(item_id), "item": jsonable_encoder(item)})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.put(
        "/items/{item_id}",
        update_item,
        params = [param("item", openapi_examples = JsonObject({"normal": JsonObject({"summary": JsonStr("A normal example"), "description": JsonStr("A **normal** item works correctly."), "value": JsonObject({"name": JsonStr("Foo"), "description": JsonStr("A very nice Item"), "price": JsonFloat(35.4), "tax": JsonFloat(3.2)})}), "converted": JsonObject({"summary": JsonStr("An example with converted data"), "description": JsonStr("FastAPI can convert price `strings` to actual `numbers` automatically"), "value": JsonObject({"name": JsonStr("Bar"), "price": JsonStr("35.4")})}), "invalid": JsonObject({"summary": JsonStr("Invalid data is rejected with an error"), "value": JsonObject({"name": JsonStr("Baz"), "price": JsonStr("thirty five point four")})})}))],
    )
    return app
