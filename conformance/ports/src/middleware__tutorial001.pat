"""middleware/tutorial001: a middleware adding a process time header."""

from std.time import perf_counter
from patapi.app import App
from patapi.http import Request, Response

def add_process_time_header(request: Request, call_next: fn(Request) -> Response) -> Response:
    """Time the request.

    request: the request.
    call_next: the rest of the app.
    returns: the response, with its time.
    """
    var start_time = perf_counter()
    var response = call_next(request)
    var process_time = perf_counter() - start_time
    response.headers["X-Process-Time"] = str(process_time)
    return response

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.middleware(add_process_time_header)
    return app
