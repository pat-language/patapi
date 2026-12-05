"""background_tasks/tutorial002: tasks from a dependency and the handler."""

from std.fs import open
from patapi.app import App, dep
from patapi.http import BackgroundTasks
from std.json import Json, JsonStr, JsonObject

def write_log(message: str):
    """Append to the log.

    message: the line.
    """
    match open("log.txt", "a"):
        case Ok(f):
            var log = f
            var written = log.write(message)
        case Err(e):
            pass

@clone
class Query:
    """The query a dependency found (a type of its own: dependencies are
    provided by type).

    q: it.
    """
    q: Option[str]

def get_query(background_tasks: BackgroundTasks, q: Option[str] = None) -> Query:
    """Get Query: log it in the background.

    background_tasks: the request's tasks.
    q: the query.
    returns: it.
    """
    match q:
        case Some(s):
            if len(s) > 0:
                var message = f"found query: {s}\n"
                background_tasks.add_task(lambda: write_log(message))
        case None:
            pass
    return Query(q)

def send_notification(email: str, background_tasks: BackgroundTasks, q: Query) -> Json:
    """Send Notification.

    email: the address.
    background_tasks: the request's tasks.
    q: the dependency's query.
    returns: a message.
    """
    var message = f"message to {email}\n"
    background_tasks.add_task(lambda: write_log(message))
    return JsonObject({"message": JsonStr("Message sent")})

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.provide(dep(get_query, "?q"))
    app.post("/send-notification/{email}", send_notification)
    return app
