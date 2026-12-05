# names: BackgroundTasks UploadFile parse_form Request Response Limits HttpError status_text read_request write_response response_bytes url_decode url_encode parse_query parse_cookies json_response text_response html_response
"""HTTP/1.1 for patapi over std.net: `Request` and `Response`, a request
reader (Content-Length or chunked bodies, size limits, keep-alive), a
response writer, and the URL helpers.

Lengths are bytes: a string is UTF-8, so the reader and the writer count
with `byte_len` and cut with `byte_slice`, never with `len` and `[i:j]`
(which count characters).
"""

import std.net
import std.sync
from std.net import Conn
from std.sync import Arc, Mutex
from std.json import Json, json_dumps

class Limits:
    """How much a request may hold.

    head: the most bytes of the request line and headers (else 431).
    body: the most bytes of the body (else 413).
    """
    head: int = 16384
    body: int = 1048576

class HttpError:
    """A request that cannot be served: the reader answers it with its
    status, then closes the connection.

    status: 400, 413 or 431.
    detail: what is wrong.
    """
    status: int
    detail: str

    @trait(Error)
    def message(self) -> str:
        """The error message.

        returns: the status and the detail.
        """
        return str(self.status) + " " + self.detail

@clone
class BackgroundTasks:
    """Work to run after the response is sent (FastAPI's
    `BackgroundTasks`): a handler or a dependency taking one adds to it,
    the same one for the whole request.

        def send(email: str, tasks: BackgroundTasks) -> Json:
            tasks.add_task(lambda: write_log(email))

    tasks: the tasks, in order (shared by the request's copies).
    """
    tasks: Arc[Mutex[list[fn()]]] = Arc(Mutex([]))

    def add_task(self, task: fn()):
        """Add a task.

        task: what to run (a lambda gives it its arguments).
        """
        var g = self.tasks.lock()
        g.append(task)

    def run(self):
        """Run the tasks, in order, and forget them."""
        var todo: list[fn()] = []
        if true:
            var g = self.tasks.lock()
            for t in g:
                todo.append(t)
            g.clear()
        for t in todo:
            t()

@clone
class UploadFile:
    """A file sent in a multipart form (FastAPI's `UploadFile`).

    filename: its name, as the client gave it.
    content_type: its content type ("" when the part has none).
    content: its bytes (a `str` holds them as they are).
    size: its size in bytes.
    headers: its part's headers, names lower-cased.
    """
    filename: str
    content_type: str = ""
    content: str = ""
    size: int = 0
    headers: dict[str, str] = {}

    def read(self) -> str:
        """The file's bytes.

        returns: them.
        """
        return self.content

def form_disposition(value: str) -> (str, Option[str]):
    """A Content-Disposition header's field name and filename.

    value: the header's value (`form-data; name="file"; filename="a.txt"`).
    returns: (the name, the filename when there is one).
    """
    var name = ""
    var filename: Option[str] = None
    for part in value.split(";"):
        var p = part.trim()
        var eq = p.find("=")
        if eq < 0:
            continue
        var key = p.byte_slice(0, eq).trim().lower()
        var v = p.byte_slice(eq + 1, p.byte_len()).trim()
        if v.starts_with("\"") and v.ends_with("\"") and v.byte_len() >= 2:
            v = v.byte_slice(1, v.byte_len() - 1)
        if key == "name":
            name = v
        elif key == "filename":
            filename = Some(v)
    return (name, filename)

def parse_form(content_type: str, body: str) -> (dict[str, list[str]], dict[str, list[UploadFile]]):
    """A request's form: its fields and its files, each name's values in
    order (Starlette's reading: an urlencoded body, or a multipart one
    whose parts with a filename are files). Any other body is no form.

    content_type: the Content-Type header.
    body: the raw body.
    returns: (the fields, the files).
    """
    var fields: dict[str, list[str]] = {}
    var files: dict[str, list[UploadFile]] = {}
    var ct = content_type.trim().lower()
    if ct.starts_with("application/x-www-form-urlencoded"):
        return (parse_query(body), files)
    if not ct.starts_with("multipart/form-data"):
        return (fields, files)
    var boundary = ""
    for part in content_type.split(";"):
        var p = part.trim()
        if p.lower().starts_with("boundary="):
            boundary = p.byte_slice(9, p.byte_len())
            if boundary.starts_with("\"") and boundary.ends_with("\""):
                boundary = boundary.byte_slice(1, boundary.byte_len() - 1)
    if boundary == "":
        return (fields, files)
    var delim = "--" + boundary
    var at = body.find(delim)
    while at >= 0:
        var start = at + delim.byte_len()
        if body.byte_slice(start, start + 2) == "--":
            break
        # past the line break after the delimiter
        if body.byte_slice(start, start + 2) == "\r\n":
            start += 2
        var next = body.find_from("\r\n" + delim, start)
        if next < 0:
            break
        var part = body.byte_slice(start, next)
        var sep = part.find("\r\n\r\n")
        var head = part.byte_slice(0, sep) if sep >= 0 else ""
        var content = part.byte_slice(sep + 4, part.byte_len()) if sep >= 0 else part
        var headers: dict[str, str] = {}
        for line in head.split("\r\n"):
            var colon = line.find(":")
            if colon > 0:
                headers[line.byte_slice(0, colon).trim().lower()] = line.byte_slice(colon + 1, line.byte_len()).trim()
        var disp = form_disposition(headers.get("content-disposition").unwrap_or(""))
        match disp[1]:
            case Some(filename):
                var f = UploadFile(
                    filename,
                    headers.get("content-type").unwrap_or(""),
                    content,
                    content.byte_len(),
                    headers.clone(),
                )
                var fs = files.get(disp[0]).unwrap_or([])
                fs.append(f)
                files[disp[0]] = fs
            case None:
                var vs = fields.get(disp[0]).unwrap_or([])
                vs.append(content)
                fields[disp[0]] = vs
        at = next + 2
    return (fields, files)

@clone
class Request:
    """An HTTP request.

    method: the method (GET, ...), upper-case.
    path: the path, still percent-encoded, without the query string.
    query: the query string (without the '?'), still encoded.
    headers: the headers, names lower-cased (repeated ones joined with
        ", ").
    body: the raw body.
    version: "HTTP/1.1" or "HTTP/1.0".
    repeated: each header given more than once: its values in order.
    """
    method: str
    path: str
    query: str = ""
    headers: dict[str, str] = {}
    body: str = ""
    version: str = "HTTP/1.1"
    repeated: dict[str, list[str]] = {}

    def header_names(self) -> list[str]:
        """The headers' names (lower-cased), each once.

        returns: them.
        """
        return [k for k in self.headers.keys()]

    def header_values(self, name: str) -> list[str]:
        """A header's values, one per occurrence ([] when absent).

        name: the name, any case.
        returns: the values.
        """
        var key = name.lower()
        match self.repeated.get(key):
            case Some(vs):
                return vs.clone()
            case None:
                pass
        match self.headers.get(key):
            case Some(v):
                return [v]
            case None:
                return []

    def header(self, name: str) -> str:
        """A header's value ("" when absent).

        name: the name, any case.
        returns: the value.
        """
        match self.headers.get(name.lower()):
            case Some(v):
                return v
            case None:
                return ""

    def query_params(self) -> dict[str, list[str]]:
        """The query string, decoded: each name's values in order.

        returns: them.
        """
        return parse_query(self.query)

    def cookies(self) -> dict[str, str]:
        """The Cookie header's pairs.

        returns: them.
        """
        return parse_cookies(self.header("cookie"))

    def keep_alive(self) -> bool:
        """Whether the connection stays open after the response (HTTP/1.1
        unless `Connection: close`; HTTP/1.0 only with `keep-alive`).

        returns: it.
        """
        var c = self.header("connection").lower()
        if self.version == "HTTP/1.0":
            return c == "keep-alive"
        return c != "close"

@clone
class Response:
    """An HTTP response.

    status: the status code.
    body: the body.
    content_type: the Content-Type ("" for none).
    headers: further headers.
    background: the request's background tasks, run once the response
        is sent.
    """
    status: int = 200
    body: str = ""
    content_type: str = "application/json"
    headers: dict[str, str] = {}
    background: Option[BackgroundTasks] = None

def status_text(status: int) -> str:
    """A status code's reason phrase.

    status: the code.
    returns: the phrase.
    """
    match status:
        case 100:
            return "Continue"
        case 200:
            return "OK"
        case 201:
            return "Created"
        case 202:
            return "Accepted"
        case 204:
            return "No Content"
        case 301:
            return "Moved Permanently"
        case 302:
            return "Found"
        case 303:
            return "See Other"
        case 304:
            return "Not Modified"
        case 307:
            return "Temporary Redirect"
        case 308:
            return "Permanent Redirect"
        case 400:
            return "Bad Request"
        case 401:
            return "Unauthorized"
        case 403:
            return "Forbidden"
        case 404:
            return "Not Found"
        case 405:
            return "Method Not Allowed"
        case 406:
            return "Not Acceptable"
        case 409:
            return "Conflict"
        case 410:
            return "Gone"
        case 411:
            return "Length Required"
        case 413:
            return "Content Too Large"
        case 415:
            return "Unsupported Media Type"
        case 422:
            return "Unprocessable Content"
        case 429:
            return "Too Many Requests"
        case 431:
            return "Request Header Fields Too Large"
        case 500:
            return "Internal Server Error"
        case 501:
            return "Not Implemented"
        case 502:
            return "Bad Gateway"
        case 503:
            return "Service Unavailable"
        case 505:
            return "HTTP Version Not Supported"
        case _:
            return "Unknown"

class Reader:
    """A connection's unread bytes.

    buf: what was read and not consumed yet.
    """
    buf: str = ""

async def fill(conn: Conn, r: var Reader) -> bool throws IoError:
    """Read more bytes.

    conn: the connection.
    r: the buffer.
    returns: false at the end of the stream.
    throws IoError: the read failed.
    """
    var chunk = await conn.read(65536)
    if chunk == "":
        return false
    r.buf += chunk
    return true

async def read_line(conn: Conn, r: var Reader, limit: int) -> str throws IoError, HttpError:
    """A line ending in CRLF (without it).

    conn: the connection.
    r: the buffer.
    limit: the most bytes.
    returns: the line.
    throws IoError: the read failed.
    throws HttpError: the line is too long or the stream ended.
    """
    while true:
        var at = r.buf.find("\r\n")
        if at >= 0:
            var line = r.buf.byte_slice(0, at)
            r.buf = r.buf.byte_slice(at + 2, r.buf.byte_len())
            return line
        if r.buf.byte_len() > limit:
            raise HttpError(400, "line too long")
        if not await fill(conn, r):
            raise HttpError(400, "unexpected end of the request")

async def read_request(
    conn: Conn,
    r: var Reader,
    limits: Limits,
) -> Option[Request] throws IoError, HttpError:
    """The next request of a connection (none at a clean end).

    conn: the connection.
    r: its unread bytes.
    limits: the size limits.
    returns: the request, or none when the client closed between
        requests.
    throws IoError: a read failed.
    throws HttpError: a malformed or too large request.
    """
    # the head: up to the blank line
    var end = -1
    while true:
        # a blank line before the request line is tolerated (RFC 9112)
        while r.buf.starts_with("\r\n"):
            r.buf = r.buf.byte_slice(2, r.buf.byte_len())
        end = r.buf.find("\r\n\r\n")
        if end >= 0:
            break
        if r.buf.byte_len() > limits.head:
            raise HttpError(431, "the request head is too large")
        if not await fill(conn, r):
            if r.buf == "":
                return None
            raise HttpError(400, "unexpected end of the request")
    if end > limits.head:
        raise HttpError(431, "the request head is too large")
    var head = r.buf.byte_slice(0, end)
    r.buf = r.buf.byte_slice(end + 4, r.buf.byte_len())
    var lines = head.split("\r\n")
    var parts = lines[0].split(" ")
    if len(parts) != 3 or parts[0] == "" or not parts[1].starts_with("/") and parts[1] != "*":
        raise HttpError(400, "malformed request line")
    var version = parts[2]
    if version != "HTTP/1.1" and version != "HTTP/1.0":
        raise HttpError(505, "unsupported version " + version)
    var headers: dict[str, str] = {}
    var repeated: dict[str, list[str]] = {}
    for i in range(1, len(lines)):
        var line = lines[i]
        var colon = line.find(":")
        if colon <= 0:
            raise HttpError(400, "malformed header line")
        var name = line.byte_slice(0, colon).lower()
        if name.trim() != name:
            raise HttpError(400, "whitespace in a header name")
        var value = line.byte_slice(colon + 1, line.byte_len()).trim()
        match headers.get(name):
            case Some(old):
                headers[name] = old + ", " + value
                match repeated.get(name):
                    case Some(vs):
                        var more = vs.clone()
                        more.append(value)
                        repeated[name] = more
                    case None:
                        repeated[name] = [old, value]
            case None:
                headers[name] = value
    var target = parts[1]
    var path = target
    var query = ""
    var q = target.find("?")
    if q >= 0:
        path = target.byte_slice(0, q)
        query = target.byte_slice(q + 1, target.byte_len())
    var body = ""
    var te = headers.get("transfer-encoding").unwrap_or("").lower()
    var cl = headers.get("content-length")
    if te != "":
        if te != "chunked":
            raise HttpError(501, "unsupported transfer encoding " + te)
        if cl.is_some():
            raise HttpError(400, "both Content-Length and Transfer-Encoding")
        body = await read_chunked(conn, r, limits)
    elif cl.is_some():
        var n = -1
        var text = cl.unwrap()
        if text.contains(","):
            raise HttpError(400, "several Content-Length values")
        match text.parse_int():
            case Some(v):
                n = v
            case None:
                n = -1
        if n < 0 or not is_digits(text):
            raise HttpError(400, "bad Content-Length")
        if n > limits.body:
            raise HttpError(413, "the body is larger than " + str(limits.body) + " bytes")
        while r.buf.byte_len() < n:
            if not await fill(conn, r):
                raise HttpError(400, "the body is shorter than its Content-Length")
        body = r.buf.byte_slice(0, n)
        r.buf = r.buf.byte_slice(n, r.buf.byte_len())
    return Some(Request(parts[0], path, query, headers, body, version, repeated))

def is_digits(s: str) -> bool:
    """Whether a text is one or more ASCII digits.

    s: the text.
    returns: it.
    """
    if s == "":
        return false
    for i in range(s.byte_len()):
        var b = int(s.byte(i))
        if b < 48 or b > 57:
            return false
    return true

async def read_chunked(conn: Conn, r: var Reader, limits: Limits) -> str throws IoError, HttpError:
    """A chunked body (RFC 9112 §7.1; extensions and trailers skipped).

    conn: the connection.
    r: its unread bytes.
    limits: the size limits.
    returns: the body.
    throws IoError: a read failed.
    throws HttpError: a malformed or too large body.
    """
    var body = ""
    while true:
        var line = await read_line(conn, r, 1024)
        var semi = line.find(";")
        var size_text = (line.byte_slice(0, semi) if semi >= 0 else line).trim()
        var size = parse_hex(size_text)
        if size < 0:
            raise HttpError(400, "bad chunk size")
        if size == 0:
            # the trailers, up to the blank line
            while true:
                var t = await read_line(conn, r, limits.head)
                if t == "":
                    return body
        if body.byte_len() + size > limits.body:
            raise HttpError(413, "the body is larger than " + str(limits.body) + " bytes")
        while r.buf.byte_len() < size + 2:
            if not await fill(conn, r):
                raise HttpError(400, "unexpected end of a chunk")
        if r.buf.byte_slice(size, size + 2) != "\r\n":
            raise HttpError(400, "a chunk does not end in CRLF")
        body += r.buf.byte_slice(0, size)
        r.buf = r.buf.byte_slice(size + 2, r.buf.byte_len())

def hex_value(b: int) -> int:
    """A hex digit's value (-1 for another byte).

    b: the byte.
    returns: 0..15, or -1.
    """
    if b >= 48 and b <= 57:
        return b - 48
    if b >= 97 and b <= 102:
        return b - 87
    if b >= 65 and b <= 70:
        return b - 55
    return -1

def parse_hex(s: str) -> int:
    """A hex number (-1 when not one, or beyond 15 digits).

    s: the digits.
    returns: the value.
    """
    if s == "" or s.byte_len() > 15:
        return -1
    var v = 0
    for i in range(s.byte_len()):
        var d = hex_value(int(s.byte(i)))
        if d < 0:
            return -1
        v = v * 16 + d
    return v

def response_bytes(res: Response, keep_alive: bool, head_only: bool) -> str:
    """A response as sent: the status line, the headers, the body.

    res: the response.
    keep_alive: whether the connection stays open.
    head_only: a HEAD request's (the headers of the body, not the body).
    returns: the text.
    """
    var out = "HTTP/1.1 " + str(res.status) + " " + status_text(res.status) + "\r\n"
    var no_body = res.status == 204 or res.status == 304 or (res.status >= 100 and res.status < 200)
    if res.content_type != "" and not no_body:
        out += "content-type: " + res.content_type + "\r\n"
    if not no_body:
        out += "content-length: " + str(res.body.byte_len()) + "\r\n"
    for k in res.headers.keys():
        out += k + ": " + res.headers[k] + "\r\n"
    out += "connection: " + ("keep-alive" if keep_alive else "close") + "\r\n\r\n"
    if no_body or head_only:
        return out
    return out + res.body

async def write_response(
    conn: Conn,
    res: Response,
    keep_alive: bool,
    head_only: bool,
) -> none throws IoError:
    """Write a response.

    conn: the connection.
    res: the response.
    keep_alive: whether the connection stays open.
    head_only: answer a HEAD request (no body).
    throws IoError: the write failed.
    """
    await conn.write(response_bytes(res, keep_alive, head_only))

def bytes_text(bs: list[int]) -> str:
    """Bytes as text (invalid UTF-8 sequences become U+FFFD).

    bs: the bytes, 0..255.
    returns: the text.
    """
    var out = ""
    var i = 0
    var n = len(bs)
    while i < n:
        var b = bs[i]
        var need = 0
        var cp = 0
        if b < 128:
            out += str(char(b))
            i += 1
            continue
        if b >= 0xC2 and b <= 0xDF:
            need = 1
            cp = b & 0x1F
        elif b >= 0xE0 and b <= 0xEF:
            need = 2
            cp = b & 0x0F
        elif b >= 0xF0 and b <= 0xF4:
            need = 3
            cp = b & 0x07
        else:
            out += str(char(0xFFFD))
            i += 1
            continue
        var ok = i + need < n
        var j = 1
        while ok and j <= need:
            var c = bs[i + j]
            if c < 0x80 or c > 0xBF:
                ok = false
            else:
                cp = cp * 64 + (c & 0x3F)
            j += 1
        var min_cp = 0x80 if need == 1 else (0x800 if need == 2 else 0x10000)
        if not ok or cp < min_cp or cp > 0x10FFFF or (cp >= 0xD800 and cp <= 0xDFFF):
            out += str(char(0xFFFD))
            i += 1
            continue
        out += str(char(cp))
        i += need + 1
    return out

def url_decode(s: str, plus_space: bool = false) -> str:
    """Decode a URL component's percent-escapes (the bytes they spell are
    UTF-8; a bad escape stays as written).

    s: the encoded text.
    plus_space: '+' means a space (a query string's form encoding).
    returns: the decoded text.
    """
    if s.find("%") < 0 and (not plus_space or s.find("+") < 0):
        return s
    var bs: list[int] = []
    var n = s.byte_len()
    var i = 0
    while i < n:
        var b = int(s.byte(i))
        if b == 37 and i + 2 < n:
            var h = hex_value(int(s.byte(i + 1)))
            var l = hex_value(int(s.byte(i + 2)))
            if h >= 0 and l >= 0:
                bs.append(h * 16 + l)
                i += 3
                continue
        if b == 43 and plus_space:
            bs.append(32)
        else:
            bs.append(b)
        i += 1
    return bytes_text(bs)

def url_encode(s: str) -> str:
    """Encode a URL component (unreserved bytes kept, others %XX).

    s: the text.
    returns: the encoded text.
    """
    var digits = "0123456789ABCDEF"
    var out = ""
    for i in range(s.byte_len()):
        var b = int(s.byte(i))
        var keep = (b >= 97 and b <= 122) or (b >= 65 and b <= 90) or (b >= 48 and b <= 57) or b == 45 or b == 95 or b == 46 or b == 126
        if keep:
            out += str(char(b))
        else:
            out += "%" + str(digits[b / 16]) + str(digits[b % 16])
    return out

def parse_query(query: str) -> dict[str, list[str]]:
    """A query string's parameters, decoded ("a=1&b=x%20y&a=2"): each
    name's values in order.

    query: the raw query (without the '?').
    returns: the parameters.
    """
    var out: dict[str, list[str]] = {}
    if query == "":
        return out
    for pair in query.split("&"):
        if pair == "":
            continue
        var eq = pair.find("=")
        var k = pair
        var v = ""
        if eq >= 0:
            k = pair.byte_slice(0, eq)
            v = pair.byte_slice(eq + 1, pair.byte_len())
        var name = url_decode(k, true)
        var value = url_decode(v, true)
        match out.get(name):
            case Some(vs):
                var more = vs.clone()
                more.append(value)
                out[name] = more
            case None:
                out[name] = [value]
    return out

def parse_cookies(header: str) -> dict[str, str]:
    """A Cookie header's pairs ("a=1; b=two").

    header: the header's value.
    returns: the cookies.
    """
    var out: dict[str, str] = {}
    for part in header.split(";"):
        var p = part.trim()
        var eq = p.find("=")
        if eq > 0:
            var v = p.byte_slice(eq + 1, p.byte_len()).trim()
            if v.starts_with("\"") and v.ends_with("\"") and v.byte_len() >= 2:
                v = v.byte_slice(1, v.byte_len() - 1)
            out[p.byte_slice(0, eq).trim()] = v
    return out

def json_response(body: Json, status: int = 200) -> Response:
    """A JSON response.

    body: the value.
    status: the status code.
    returns: the response.
    """
    return Response(
        status,
        json_dumps(body, ensure_ascii = false, separators = (",", ":")),
        "application/json",
        {},
    )

def text_response(body: str, status: int = 200) -> Response:
    """A plain-text response.

    body: the text.
    status: the status code.
    returns: the response.
    """
    return Response(status, body, "text/plain; charset=utf-8", {})

def html_response(body: str, status: int = 200) -> Response:
    """An HTML response.

    body: the page.
    status: the status code.
    returns: the response.
    """
    return Response(status, body, "text/html; charset=utf-8", {})
