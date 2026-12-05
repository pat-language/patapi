"""static_files/tutorial001: a mounted directory."""

from patapi.app import App, StaticFiles

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.mount("/static", StaticFiles("static"))
    return app
