"""background_tasks/tutorial001: a task after the response."""

from std.fs import write_file
from patapi.app import App
from patapi.http import BackgroundTasks
from std.json import Json, JsonStr, JsonObject

def write_notification(email: str, message: str = ""):
    """Write the notification.

    email: the address.
    message: the message.
    """
    var written = write_file("log.txt", f"notification for {email}: {message}")

def send_notification(email: str, background_tasks: BackgroundTasks) -> Json:
    """Send Notification.

    email: the address.
    background_tasks: the request's tasks.
    returns: a message.
    """
    var e = email
    background_tasks.add_task(lambda: write_notification(e, "some notification"))
    return JsonObject({"message": JsonStr("Notification sent in the background")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/send-notification/{email}", send_notification)
    return app
