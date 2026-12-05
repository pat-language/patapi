"""path_params/tutorial005: an enum path parameter."""

from patapi.app import App
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

enum ModelName:
    """The models.

    alexnet: AlexNet.
    resnet: ResNet.
    lenet: LeNet.
    """
    alexnet
    resnet
    lenet

def get_model(model_name: ModelName) -> Json:
    """Get Model.

    model_name: the model.
    returns: a message.
    """
    match model_name:
        case alexnet:
            return JsonObject(
                {"model_name": JsonStr("alexnet"), "message": JsonStr("Deep Learning FTW!")},
            )
        case lenet:
            return JsonObject(
                {"model_name": JsonStr("lenet"), "message": JsonStr("LeCNN all the images")},
            )
        case resnet:
            return JsonObject(
                {"model_name": JsonStr("resnet"), "message": JsonStr("Have some residuals")},
            )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.get("/models/{model_name}", get_model)
    return app
