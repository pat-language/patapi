# names: Route Param Seg Op OutSpec parse_template match_path
"""patapi's routes: a template such as `/users/{id}?skip=0&limit=10`
names the path parameters (in braces) and the query parameters (after
the '?', with an optional default); the handler's type, read with
`type_desc`, gives every parameter's type. `parse_template` compiles a
template; `match_path` matches a request path against its segments."""

from http import url_decode
from patdyn.types import TType, TypeSet
from std.json import Json, JsonNull

@clone
class Seg:
    """A part of a path template: literal text, or a parameter.

    text: the literal text, or the parameter's name.
    kind: "lit", or the parameter's converter as Starlette has them:
        "str" (up to the next '/'), "path" (the rest, slashes included),
        "int" (digits), "float" (digits, a fraction).
    """
    text: str
    kind: str

@clone
class OutSpec:
    """How a route's result becomes its response.

    response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
    response_model_include: the only fields of the response kept (top level; [] keeps them all).
    response_model_exclude: fields of the response dropped (top level).
    response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
    response_model_exclude_defaults: drop the fields equal to their defaults.
    response_model_exclude_none: drop the fields that are null.
    response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
    """
    response_model: str = ""
    response_model_include: list[str] = []
    response_model_exclude: list[str] = []
    response_model_exclude_unset: bool = false
    response_model_exclude_defaults: bool = false
    response_model_exclude_none: bool = false
    response_class: str = ""

@clone
class Op:
    """A route's options that only OpenAPI reads.

    tags: the operation's tags (OpenAPI).
    summary: the operation's summary (OpenAPI; the handler's name by default).
    description: the operation's description (OpenAPI; the handler's docstring by default).
    response_description: the success response's description (OpenAPI).
    deprecated: whether the operation is deprecated (OpenAPI).
    include_in_schema: whether the operation is in the OpenAPI document.
    operation_id: the operation id (OpenAPI; FastAPI's by default).
    responses: further responses (OpenAPI's `responses`, by status).
    """
    tags: list[str] = []
    summary: str = ""
    description: str = ""
    response_description: str = "Successful Response"
    deprecated: bool = false
    include_in_schema: bool = true
    operation_id: str = ""
    responses: Json = JsonNull

@clone
class Param:
    """One handler parameter taken from the request.

    name: its name (the template's; a header's lower-cased).
    source: "path", "query", "header", "cookie", "body", "request", or
        "dep" (a dependency's result, by the parameter's type).
    default: the query parameter's default as written ("" with none).
    has_default: whether the template gives a default.
    ty: its type (from the handler).
    defaults: a list parameter's defaults (the name repeated:
        `?q=foo&q=bar`), else the default alone.
    dep: a "dep" parameter's provider (its index in the app's
        providers), -1 for the others.
    cons: its constraints (the handler's `int[ge=1]`: a JSON object),
        null for none.
    pyname: the handler's name for it.
    hidden: whether OpenAPI leaves it out (`include_in_schema=false`).
    embed: a body parameter read from the body's member of its name
        (`Body(embed=True)`; several body parameters are each embedded).
    openapi_examples: its named examples for the docs (null: none).
    model: a parameter model (its class's fields from its source).
    security: a security scheme's own parameter (OpenAPI lists the scheme,
        not it).
    has_value_default: whether the handler gives it a default.
    value_default: the handler's default, as JSON.
    convert_underscores: a header model's field names with `-` for `_`.
    after: the validators run on its value (their box addresses;
        pydantic's `AfterValidator`).
    """
    name: str
    source: str
    default: str
    has_default: bool
    ty: TType
    defaults: list[str] = []
    dep: int = -1
    cons: Json = JsonNull
    pyname: str = ""
    hidden: bool = false
    embed: bool = false
    openapi_examples: Json = JsonNull
    model: bool = false
    security: bool = false
    has_value_default: bool = false
    value_default: Json = JsonNull
    convert_underscores: bool = true
    after: list[int] = []

class Route:
    """A registered route.

    method: the HTTP method.
    template: the template as written.
    path: the path part as written (`/files/{name:path}`).
    path_format: the path with its converters left out
        (`/files/{name}`): OpenAPI's key, the operation id's.
    name: the handler's name (OpenAPI's summary and operation id).
    segments: the path's parts.
    params: the handler's parameters, in order.
    result_type: the handler's result type.
    handler: the handler's box address.
    status: the status of a successful response.
    op: the options OpenAPI reads.
    types: the classes and enums the handler's type reaches.
    out: the response's type (`response_model`), the result's by default.
    out_types: the classes and enums `out` reaches.
    pre: the dependencies run before the handler (`dependencies = [...]`:
        their indexes in the app's providers).
    media: the success response's media type ("": JSON).
    shaping: how the result becomes the response (include, exclude, ...).
    security: a dependency's security scheme (null for none).
    """
    method: str
    template: str
    path: str
    path_format: str
    name: str
    segments: list[Seg]
    params: list[Param]
    result_type: TType
    handler: int
    status: int
    op: Op
    types: TypeSet
    out: TType
    out_types: TypeSet
    pre: list[int] = []
    media: str = ""
    shaping: OutSpec = OutSpec()
    security: Json = JsonNull

def parse_template(
    template: str,
) -> (str, list[Seg], list[(str, bool, list[str])]) throws ValueError:
    """A template's path, its parts and its query parameters.

    template: `/users/{id}?skip=0&q`; a path parameter may name its
        converter: `{name:path}`, `{n:int}`, `{x:float}`, `{s:str}`.
    returns: (the path as written, its parts, (name, has a default,
        its defaults) per query parameter; a name given again adds a
        default: a list's).
    throws ValueError: a malformed template.
    """
    var path = template
    var query = ""
    var q = template.find("?")
    if q >= 0:
        path = template.byte_slice(0, q)
        query = template.byte_slice(q + 1, template.byte_len())
    if not path.starts_with("/"):
        raise ValueError(f"route `{template}`: the path starts with '/'")
    var segs: list[Seg] = []
    var seen: list[str] = []
    var rest = path
    while rest != "":
        var open = rest.find("{")
        if open < 0:
            segs.append(Seg(rest, "lit"))
            break
        if open > 0:
            segs.append(Seg(rest.byte_slice(0, open), "lit"))
        var close = rest.find_from("}", open)
        if close < 0:
            raise ValueError(f"route `{template}`: an unclosed `{{`")
        var inner = rest.byte_slice(open + 1, close).trim()
        var name = inner
        var kind = "str"
        var colon = inner.find(":")
        if colon >= 0:
            name = inner.byte_slice(0, colon).trim()
            kind = inner.byte_slice(colon + 1, inner.byte_len()).trim()
        if not ["str", "path", "int", "float"].contains(kind):
            raise ValueError(f"route `{template}`: unknown converter `{kind}` (str, path, int, float)")
        if name == "" or seen.contains(name):
            raise ValueError(f"route `{template}`: path parameter `{name}` is empty or given twice")
        seen.append(name)
        segs.append(Seg(name, kind))
        rest = rest.byte_slice(close + 1, rest.byte_len())
    var qs: list[(str, bool, list[str])] = []
    if query != "":
        for part in query.split("&"):
            if part == "":
                continue
            var eq = part.find("=")
            var name = part
            var dflt = ""
            if eq >= 0:
                name = part.byte_slice(0, eq)
                dflt = url_decode(part.byte_slice(eq + 1, part.byte_len()), true)
            var colon = name.find(":")
            if colon >= 0:
                name = name.byte_slice(0, colon)
            name = name.trim()
            var again = -1
            for i in range(len(qs)):
                if qs[i][0] == name:
                    again = i
            if again >= 0 and eq >= 0 and qs[again][1]:
                var ds = qs[again][2].clone()
                ds.append(dflt.trim())
                qs[again] = (name, true, ds)
                continue
            if name == "" or seen.contains(name):
                raise ValueError(f"route `{template}`: query parameter `{name}` is empty or given twice")
            seen.append(name)
            qs.append((name, eq >= 0, [dflt.trim()] if eq >= 0 else []))
    return (path, segs, qs)

def path_format(segs: list[Seg]) -> str:
    """A path with its converters left out (`/files/{name}`).

    segs: its parts.
    returns: the path.
    """
    var out = ""
    for s in segs:
        if s.kind == "lit":
            out += s.text
        else:
            out += "{" + s.text + "}"
    return out

def is_digit(b: int) -> bool:
    """Whether a byte is an ASCII digit.

    b: the byte.
    returns: it.
    """
    return b >= 48 and b <= 57

def param_end(kind: str, path: str, pos: int) -> int:
    """Where a parameter's longest match from pos ends (-1: none):
    Starlette's converters' patterns.

    kind: the converter.
    path: the decoded path.
    pos: where the parameter starts.
    returns: the end.
    """
    var n = path.byte_len()
    var i = pos
    if kind == "path":
        return n
    if kind == "int" or kind == "float":
        while i < n and is_digit(int(path.byte(i))):
            i += 1
        if i == pos:
            return -1
        if kind == "float" and i < n and path.byte(i) == 46:
            var k = i + 1
            while k < n and is_digit(int(path.byte(k))):
                k += 1
            if k > i + 1:
                i = k
        return i
    while i < n and path.byte(i) != 47:
        i += 1
    return i if i > pos else -1

def bytes_at(path: str, pos: int, lit: str) -> bool:
    """Whether a text's bytes are at pos in a path.

    path: the path.
    pos: where.
    lit: the text.
    returns: it.
    """
    var m = lit.byte_len()
    if pos + m > path.byte_len():
        return false
    for i in range(m):
        if path.byte(pos + i) != lit.byte(i):
            return false
    return true

def match_from(segs: list[Seg], k: int, path: str, pos: int, out: var dict[str, str]) -> bool:
    """Whether parts k and on match the path from pos (a parameter takes
    the longest text the rest still matches after).

    segs: the parts.
    k: the first part.
    path: the decoded path.
    pos: where.
    out: the parameters' values, filled.
    returns: whether it matches.
    """
    if k == len(segs):
        return pos == path.byte_len()
    var s = segs[k]
    if s.kind == "lit":
        var m = s.text.byte_len()
        if bytes_at(path, pos, s.text):
            return match_from(segs, k + 1, path, pos + m, out)
        return false
    var end = param_end(s.kind, path, pos)
    if end < 0:
        return false
    # the longest first, as a regular expression's greedy match; `path`
    # may be empty, the others take a character at least
    var least = pos if s.kind == "path" else pos + 1
    var e = end
    var n = path.byte_len()
    while e >= least:
        # a cut falls between characters
        if e < n and int(path.byte(e)) & 192 == 128:
            e -= 1
            continue
        var value = path.byte_slice(pos, e)
        var ok = s.kind != "float" or not value.ends_with(".")
        if ok and match_from(segs, k + 1, path, e, out):
            out[s.text] = value
            return true
        e -= 1
    return false

def match_path(segs: list[Seg], path: str) -> Option[dict[str, str]]:
    """Match a request path (Starlette's: the decoded path against the
    template's pattern).

    segs: the route's parts.
    path: the request's path (encoded).
    returns: the path parameters' values, or none.
    """
    var out: dict[str, str] = {}
    if match_from(segs, 0, url_decode(path), 0, out):
        return Some(out)
    return None
