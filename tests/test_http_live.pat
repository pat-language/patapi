"""patapi over real sockets: keep-alive, UTF-8 bodies, chunked bodies,
size limits, malformed requests, HEAD; and the URL helpers."""

import std.net
from std.net import listen, connect, Conn, Listener
from std.future import block_on, gather, sleep
from std.time import perf_counter
from std.sync import Arc
from patapi.app import App, get, post, serve_conn
from patapi.http import url_decode, url_encode, parse_query, Limits

@clone
class Note:
    """A note.

    text: its text.
    """
    text: str

def echo(n: Note) -> Note:
    """Echo a note, its text doubled.

    n: the note.
    returns: the note.
    """
    return Note(n.text + n.text)

def hello(name: str) -> str:
    """A greeting.

    name: who.
    returns: the greeting.
    """
    return "héllo " + name

def make() -> App:
    """The app (bodies up to 1000 bytes, heads up to 2000).

    returns: it.
    """
    var app = App("t", "0.1")
    app.limits = Limits(2000, 1000)
    app.add(post("/echo", echo))
    app.add(get("/hello/{name}", hello))
    return app

async def serve_one(app: Arc[App], l: Listener) -> str throws IoError:
    """Serve one connection to its end.

    app: the app.
    l: the listener.
    returns: "served".
    throws IoError: a socket failed.
    """
    var c = await l.accept()
    await serve_conn(app, c)
    return "served"

async def send_raw(port: int, raw: str) -> str throws IoError:
    """Send raw request bytes and read until the server closes.

    port: the port.
    raw: the bytes.
    returns: everything the server sent.
    throws IoError: a socket failed.
    """
    var c = await connect("127.0.0.1", port)
    await c.write(raw)
    var out = ""
    while true:
        var chunk = await c.read(65536)
        if chunk == "":
            break
        out += chunk
    c.close()
    return out

async def pair(app: Arc[App], l: Listener, raw: str) -> str throws IoError:
    """A server and a client together.

    app: the app.
    l: the listener.
    raw: the client's bytes.
    returns: the client's output.
    throws IoError: a socket failed.
    """
    var port = l.port()
    var rs = await gather([serve_one(app, l), send_raw(port, raw)])
    return rs[1]

def exchange(raw: str) -> str throws IoError:
    """One connection's exchange with a fresh app.

    raw: the request bytes.
    returns: the response bytes.
    throws IoError: a socket failed.
    """
    var l = listen("127.0.0.1", 0)?
    return block_on(pair(Arc(make()), l, raw))

def body_of(resp: str) -> str:
    """A response's body (after the blank line).

    resp: the response.
    returns: the body.
    """
    var at = resp.find("\r\n\r\n")
    return resp.byte_slice(at + 4, resp.byte_len())

def test_keep_alive_two_requests() throws IoError:
    """Two requests on one connection, the second closing it.

    throws IoError: a socket failed.
    """
    var out = exchange(
        "GET /hello/a HTTP/1.1\r\nHost: x\r\n\r\nGET /hello/b HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n",
    )
    assert out.contains("\"héllo a\""), out
    assert out.contains("\"héllo b\""), out
    assert out.contains("connection: keep-alive") and out.contains("connection: close"), out

def test_utf8_body_and_lengths() throws IoError:
    """Bug 6: a body beyond ASCII is read by its byte length, and the
    response's Content-Length counts bytes.

    throws IoError: a socket failed.
    """
    var body = "{\"text\": \"é😀\"}"
    var out = exchange(
        "POST /echo HTTP/1.1\r\nHost: x\r\nContent-Type: application/json\r\nContent-Length: " + str(body.byte_len()) + "\r\nConnection: close\r\n\r\n" + body,
    )
    assert out.starts_with("HTTP/1.1 200 OK"), out
    var b = body_of(out)
    assert b == "{\"text\":\"é😀é😀\"}", b
    assert out.contains("content-length: " + str(b.byte_len()) + "\r\n"), out
    var out2 = exchange("GET /hello/%C3%A9t%C3%A9 HTTP/1.1\r\nConnection: close\r\n\r\n")
    assert body_of(out2) == "\"héllo été\"", out2

def test_chunked_body() throws IoError:
    """A chunked request body is reassembled.

    throws IoError: a socket failed.
    """
    var out = exchange(
        "POST /echo HTTP/1.1\r\nContent-Type: application/json\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n5\r\n{\"tex\r\n9;x=1\r\nt\": \"ab\"}\r\n0\r\n\r\n",
    )
    assert body_of(out) == "{\"text\":\"abab\"}", out

def test_limits_and_malformed() throws IoError:
    """Bug 8: a body over the limit is 413, a head over it 431, a bad
    Content-Length or request line 400; the connection closes after.

    throws IoError: a socket failed.
    """
    var big = exchange("POST /echo HTTP/1.1\r\nContent-Length: 5000\r\n\r\n")
    assert big.starts_with("HTTP/1.1 413 "), big
    var head = exchange(
        "GET /hello/a HTTP/1.1\r\nX-Big: " + "".join(["a" for i in range(3000)]) + "\r\n\r\n",
    )
    assert head.starts_with("HTTP/1.1 431 "), head
    var cl = exchange("POST /echo HTTP/1.1\r\nContent-Length: 12x\r\n\r\n")
    assert cl.starts_with("HTTP/1.1 400 "), cl
    var line = exchange("NONSENSE\r\n\r\n")
    assert line.starts_with("HTTP/1.1 400 "), line
    var ver = exchange("GET / HTTP/2.0\r\n\r\n")
    assert ver.starts_with("HTTP/1.1 505 "), ver

def test_head_has_no_body() throws IoError:
    """HEAD answers GET's headers without the body.

    throws IoError: a socket failed.
    """
    var out = exchange("HEAD /hello/a HTTP/1.1\r\nConnection: close\r\n\r\n")
    assert out.starts_with("HTTP/1.1 200 OK"), out
    assert out.contains("content-length: 10\r\n"), out
    assert body_of(out) == "", out

def test_url_helpers():
    """Bug 7: an escape at the very end is decoded, escapes spell UTF-8,
    a bad escape stays; '+' is a space in a query only."""
    assert url_decode("a%41") == "aA"
    assert url_decode("%C3%A9t%C3%A9") == "été"
    assert url_decode("100%") == "100%"
    assert url_decode("%zz") == "%zz"
    assert url_decode("a+b") == "a+b"
    assert url_decode("a+b", true) == "a b"
    assert url_encode("é a/b") == "%C3%A9%20a%2Fb"
    var q = parse_query("a=1&b=x%20y&a=2&c")
    assert q["a"] == ["1", "2"]
    assert q["b"] == ["x y"]
    assert q["c"] == [""]

def slow() -> int:
    """Busy for 1.5 s (a synchronous handler doing work).

    returns: a count.
    """
    var start = perf_counter()
    var n = 0
    while perf_counter() - start < 1.5:
        n += 1
    return n

def fast() -> int:
    """At once.

    returns: 1.
    """
    return 1

async def serve_n(app: Arc[App], l: Listener, n: int) -> str throws IoError:
    """Accept n connections, each served by a task of its own, detached,
    as `serve` serves them (the clients wait for their answers).

    app: the app.
    l: the listener.
    n: how many.
    returns: "served".
    throws IoError: a socket failed.
    """
    for i in range(n):
        var c = await l.accept()
        (spawn serve_conn(app.clone(), c)).detach()
    return "served"

async def timed(port: int, raw: str, delay: float) -> str throws IoError:
    """Send a request after a delay; its elapsed time.

    port: the port.
    raw: the request.
    delay: seconds to wait first.
    returns: the seconds it took, as text.
    throws IoError: a socket failed.
    """
    await sleep(delay)
    var start = perf_counter()
    var out = await send_raw(port, raw)
    assert out.starts_with("HTTP/1.1 200"), out
    return str(perf_counter() - start)

async def slow_and_fast(l: Listener) -> list[str] throws IoError:
    """A slow request, then a fast one while it runs.

    l: the listener.
    returns: the server's result and both times.
    throws IoError: a socket failed.
    """
    var app = App("t", "0.1")
    app.get("/slow", slow)
    app.get("/fast", fast)
    var port = l.port()
    return await gather(
        [serve_n(Arc(app), l, 2), timed(port, "GET /slow HTTP/1.1\r\nConnection: close\r\n\r\n", 0.0), timed(port, "GET /fast HTTP/1.1\r\nConnection: close\r\n\r\n", 0.1)],
    )

def test_slow_handler_does_not_hold_others() throws IoError:
    """A synchronous handler busy for 1.5 s holds its connection's task,
    not the server: a request sent meanwhile is answered at once.

    throws IoError: a socket failed.
    """
    var l = listen("127.0.0.1", 0)?
    var rs = block_on(slow_and_fast(l))
    var slow_s = rs[1].parse_float().unwrap()
    var fast_s = rs[2].parse_float().unwrap()
    assert slow_s >= 1.4, rs[1]
    assert fast_s < 0.5, rs[2]
