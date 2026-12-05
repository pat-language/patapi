# names: TestClient
"""patapi's TestClient: requests answered by an App in process, without
a socket (FastAPI's TestClient): `client.get("/users/1")`,
`client.post("/users", "{\"name\": \"ada\"}")`."""

from app import App
from http import Request, Response

class TestClient:
    """An App to send requests to.

    app: the application.
    headers: headers sent with every request (names lower-case).
    """
    app: App
    headers: dict[str, str] = {}

    def start(self):
        """Run the app's startup functions (FastAPI's `with TestClient(app)`
        entering)."""
        for hook in self.app.startup:
            hook()

    def stop(self):
        """Run the app's shutdown functions (leaving the `with`)."""
        for hook in self.app.shutdown:
            hook()

    def request(
        self,
        method: str,
        target: str,
        body: str = "",
        headers: dict[str, str] = {},
    ) -> Response:
        """Send a request.

        method: the method.
        target: the path, with its query string.
        body: the body (JSON for a JSON body).
        headers: its headers (names any case).
        returns: the app's response.
        """
        var hs: dict[str, str] = {}
        for k in self.headers.keys():
            hs[k] = self.headers[k]
        for k in headers.keys():
            hs[lower(k)] = headers[k]
        if body != "" and hs.get("content-type").is_none():
            hs["content-type"] = "application/json"
        var path = target
        var query = ""
        var q = target.find("?")
        if q >= 0:
            path = target.byte_slice(0, q)
            query = target.byte_slice(q + 1, target.byte_len())
        var res = self.app.dispatch(Request(method, path, query, hs, body, "HTTP/1.1"))
        # the background tasks, after the response as a server runs them
        match res.background:
            case Some(b):
                b.run()
            case None:
                pass
        return res

    def get(self, target: str, headers: dict[str, str] = {}) -> Response:
        """A GET.

        target: the path and query.
        headers: its headers.
        returns: the response.
        """
        return self.request("GET", target, "", headers)

    def delete(self, target: str, headers: dict[str, str] = {}) -> Response:
        """A DELETE.

        target: the path and query.
        headers: its headers.
        returns: the response.
        """
        return self.request("DELETE", target, "", headers)

    def post(self, target: str, body: str = "", headers: dict[str, str] = {}) -> Response:
        """A POST.

        target: the path and query.
        body: the body.
        headers: its headers.
        returns: the response.
        """
        return self.request("POST", target, body, headers)

    def put(self, target: str, body: str = "", headers: dict[str, str] = {}) -> Response:
        """A PUT.

        target: the path and query.
        body: the body.
        headers: its headers.
        returns: the response.
        """
        return self.request("PUT", target, body, headers)

    def patch(self, target: str, body: str = "", headers: dict[str, str] = {}) -> Response:
        """A PATCH.

        target: the path and query.
        body: the body.
        headers: its headers.
        returns: the response.
        """
        return self.request("PATCH", target, body, headers)

def lower(s: str) -> str:
    """ASCII lower case.

    s: the text.
    returns: it.
    """
    var out = ""
    for c in s:
        out += str(char(int(c) + 32)) if c >= 'A' and c <= 'Z' else str(c)
    return out
