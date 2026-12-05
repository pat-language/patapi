# names: App APIRouter StaticFiles HTTPException RequestValidationError http_exception_handler request_validation_exception_handler Cors RouteSpec ParamSpec param Dep dep Validator validator get post put patch delete serve serve_conn
"""patapi's App: routes registered by call, requests dispatched to typed
handlers, JSON in and out, OpenAPI and the docs page, the server.

    app.add(get("/users/{id}", get_user))
    app.add(get("/users?skip=0&limit=10", list_users))
    app.add(post("/users", create_user, status = 201))
    app.add(get("/me", me, headers = ["x-token"], cookies = ["session"]))

A handler's parameters are, in order: the path parameters (the
template's `{name}`s), the query parameters (after the '?'; `name=value`
gives a default, an `Option[T]` parameter may be left out, a `list[T]`
one takes every repetition), the `headers`, the `cookies`, then at most
one body parameter (any JSON-shaped type: a class, a list, a dict, ...),
then at most one `Request`. The types come from the handler itself
(`type_desc`): a request's text is converted and validated to them, and
a miss is a 422 in FastAPI's shape. A handler that raises
`HTTPException` answers with its status; any other raise is a 500.
"""

import std.sync
from std.sync import Arc
from std.net import Conn, Listener, listen
from std.future import spawn_local
from std.fs import read_file
from http import url_decode, BackgroundTasks, UploadFile, parse_form, Request, Response, Limits, HttpError, Reader, read_request, write_response, status_text, json_response, html_response, text_response, parse_query, parse_cookies
from routing import Route, Param, Seg, Op, OutSpec, parse_template, match_path, path_format
from responses import ServerSentEvent, format_sse_event
from openapi import openapi_doc, docs_page, redoc_page, oauth2_redirect_page
from std.json import json_dumps, Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject, json_loads
from patdyn.types import TType, TypeSet, parse_type_desc
from patdyn.typed import gen_call, error_result, enum_payload, option_some, is_union, FieldError, CallResult, encode_box, decode_json, call_typed, call_typed_catching, release_box, retain_box, is_json_enum, constrain
from patdyn.rich import rich_kind, date_kind
from patdyn.dyn import value_enum_name, fn_addr, fn_name, fn_param_names, fn_param_constraints, fn_param_defaults, jbox, cast

@clone
class HTTPException:
    """An HTTP error a handler raises (declare `throws HTTPException`):
    the response is `{"detail": detail}` with its status and headers.

    status: the status code.
    detail: the message.
    headers: further response headers.
    """
    status: int
    detail: str = ""
    headers: dict[str, str] = {}

    @trait(Error)
    def message(self) -> str:
        """The error message.

        returns: the status and the detail.
        """
        return str(self.status) + ": " + self.detail

@clone
class RequestValidationError:
    """A request that does not validate (FastAPI's): the handler of this
    type (`app.exception_handler`) answers it instead of the 422.

    errors: pydantic's errors, as FastAPI's 422 lists them.
    body: the request's body as JSON (null when it has none or it is
        not JSON).
    """
    errors: list[Json]
    body: Json = JsonNull

    @trait(Error)
    def message(self) -> str:
        """The error message.

        returns: how many errors.
        """
        return f"{len(self.errors)} validation error(s)"

@clone
class Cors:
    """Cross-origin access (CORS): which origins, methods and headers a
    browser may use.

    origins: the allowed origins ("*" for any).
    methods: the allowed methods.
    headers: the allowed request headers ("*" for any).
    credentials: whether cookies may be sent.
    max_age: how long a preflight answer holds, in seconds.
    expose_headers: the response headers a browser may read.
    """
    origins: list[str] = ["*"]
    methods: list[str] = ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"]
    headers: list[str] = ["*"]
    credentials: bool = false
    max_age: int = 600
    expose_headers: list[str] = []

@clone
class Dep:
    """A dependency (FastAPI's `Depends`): a function whose parameters come
    from the request as a route's do (the query parameters of its
    template, its headers, its cookies, a `Request`) or from other
    dependencies (by type). `app.provide(dep(f, ...))` hands its result to
    every handler parameter of its result type; a route's `dependencies =
    [dep(f, ...)]` run before its handler. A dependency runs once a
    request; one that raises `HTTPException` answers the request.

    desc: the function's `type_desc`.
    handler: its box address.
    template: its query parameters (`?q&skip=0`; "" for none).
    headers: its header parameters.
    cookies: its cookie parameters.
    params: its parameters' settings (`param(name, depends = ...)`: a
        sub-dependency by name).
    security: the security scheme it checks (OpenAPI's, by its name;
        null for none).
    """
    desc: str
    handler: int
    template: str
    headers: list[str]
    cookies: list[str]
    params: list[ParamSpec] = []
    security: Json = JsonNull

def dep[F](
    f: F,
    template: str = "",
    headers: list[str] = [],
    cookies: list[str] = [],
    params: list[ParamSpec] = [],
) -> Dep:
    """A dependency (see `Dep`).

    f: the function.
    template: its query parameters (`?q&skip=0`).
    headers: its header parameters.
    cookies: its cookie parameters.
    params: its parameters' settings (a sub-dependency by name:
        `param("token", depends = oauth2_scheme)`).
    returns: the dependency.
    """
    return Dep(type_desc(f), fn_addr(f), template, headers.clone(), cookies.clone(), params.clone())

@clone
class Validator:
    """A function a parameter's value goes through once converted
    (pydantic's `AfterValidator`): it takes the value (an Option's
    content) and returns the value the handler gets; a `ValueError` it
    throws is the request's 422 (`value_error`, "Value error, " and its
    message), an `AssertError` too (`assertion_error`).

    desc: the function's `type_desc`.
    handler: its box address.
    """
    desc: str
    handler: int

def validator[F](f: F) -> Validator:
    """A validator (see `Validator`), for `param(name, after = [...])`.

    f: the function.
    returns: the validator.
    """
    return Validator(type_desc(f), fn_addr(f))

@clone
class ParamSpec:
    """Settings of one handler parameter (made by `param`).

    name: the handler's name for it.
    alias: its name in the request ("": its own; a header's has `-`
        for `_`).
    include_in_schema: whether OpenAPI lists it.
    embed: a body parameter read from the body's member of its name
        (FastAPI's `Body(embed=True)`).
    openapi_examples: named examples for the docs (OpenAPI's `examples`:
        `{"name": {"summary": ..., "value": ...}}`).
    source: a class parameter's source: "query", "header" or "cookie"
        (its fields are that many parameters: FastAPI's parameter
        models); "" for the others.
    convert_underscores: a header model's field names with `-` for `_`
        (FastAPI's `Header(convert_underscores=...)`).
    depends: the dependency whose result it is (FastAPI's `Depends` on a
        parameter; one at most).
    after: the validators its value goes through, in order (pydantic's
        `AfterValidator`s).
    """
    name: str
    alias: str = ""
    include_in_schema: bool = true
    embed: bool = false
    openapi_examples: Json = JsonNull
    source: str = ""
    convert_underscores: bool = true
    depends: list[Dep] = []
    after: list[Validator] = []

def param(
    name: str,
    alias: str = "",
    include_in_schema: bool = true,
    embed: bool = false,
    openapi_examples: Json = JsonNull,
    source: str = "",
    convert_underscores: bool = true,
    depends: list[Dep] = [],
    after: list[Validator] = [],
) -> ParamSpec:
    """Settings of one handler parameter: what concerns the parameter,
    not its type (the type's constraints and annotations go in the
    type, as `int[ge=1, title="The id"]`).

    name: the handler's name for it.
    alias: its name in the request (FastAPI's `alias`).
    include_in_schema: whether OpenAPI lists it.
    embed: a body parameter read from the body's member of its name.
    openapi_examples: named examples for the docs (OpenAPI's `examples`).
    source: a class parameter whose fields come from the query, the
        headers or the cookies ("query", "header", "cookie": FastAPI's
        parameter models).
    convert_underscores: a header model's field names with `-` for `_`.
    depends: the dependency whose result it is (`depends = [dep(f)]`).
    after: the validators its value goes through
        (`after = [validator(check_id)]`).
    returns: the settings, for a route's `params`.
    """
    return ParamSpec(
        name,
        alias,
        include_in_schema,
        embed,
        openapi_examples.clone(),
        source,
        convert_underscores,
        depends.clone(),
        after.clone(),
    )

@clone
class RouteSpec:
    """A route to register: its method, its template, its handler with the
    handler's type, and its options (made by `get`, `post`, ...).

    method: the HTTP method.
    template: the path, then the query parameters.
    desc: the handler's `type_desc`.
    handler: the handler's box address.
    status: the status of a success.
    headers: the header parameters.
    cookies: the cookie parameters.
    op: the options OpenAPI reads.
    out: how the result becomes the response.
    dependencies: the dependencies run before the handler.
    params: single parameters' settings.
    """
    method: str
    template: str
    desc: str
    handler: int
    status: int
    headers: list[str]
    cookies: list[str]
    op: Op
    out: OutSpec
    dependencies: list[Dep] = []
    params: list[ParamSpec] = []

def get[H](
    template: str,
    handler: H,
    status: int = 200,
    headers: list[str] = [],
    cookies: list[str] = [],
    tags: list[str] = [],
    summary: str = "",
    description: str = "",
    response_description: str = "Successful Response",
    deprecated: bool = false,
    include_in_schema: bool = true,
    operation_id: str = "",
    response_model: str = "",
    response_model_include: list[str] = [],
    response_model_exclude: list[str] = [],
    response_model_exclude_unset: bool = false,
    response_model_exclude_defaults: bool = false,
    response_model_exclude_none: bool = false,
    response_class: str = "",
    responses: Json = JsonNull,
    dependencies: list[Dep] = [],
    params: list[ParamSpec] = [],
) -> RouteSpec:
    """A GET route (HEAD is answered by it too).

    template: the path, then the query parameters.
    handler: the handler function.
    status: the status of a success (FastAPI's `status_code`).
    headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
    cookies: the cookie parameters.
    tags: the operation's tags (OpenAPI).
    summary: the operation's summary (OpenAPI; the handler's name by default).
    description: the operation's description (OpenAPI; the handler's docstring by default).
    response_description: the success response's description (OpenAPI).
    deprecated: whether the operation is deprecated (OpenAPI).
    include_in_schema: whether the operation is in the OpenAPI document.
    operation_id: the operation id (OpenAPI; FastAPI's by default).
    response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
    response_model_include: the only fields of the response kept (top level; [] keeps them all).
    response_model_exclude: fields of the response dropped (top level).
    response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
    response_model_exclude_defaults: drop the fields equal to their defaults.
    response_model_exclude_none: drop the fields that are null.
    response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
    responses: further responses (OpenAPI's `responses`, by status).
    dependencies: the dependencies run before the handler.
    params: settings of single parameters (`param`).
    returns: the route, for `app.add` (or a router's).
    """
    return RouteSpec(
        "GET",
        template,
        type_desc(handler),
        fn_addr(handler),
        status,
        headers.clone(),
        cookies.clone(),
        Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()),
        OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class),
        dependencies.clone(),
        params.clone(),
    )

def post[H](
    template: str,
    handler: H,
    status: int = 200,
    headers: list[str] = [],
    cookies: list[str] = [],
    tags: list[str] = [],
    summary: str = "",
    description: str = "",
    response_description: str = "Successful Response",
    deprecated: bool = false,
    include_in_schema: bool = true,
    operation_id: str = "",
    response_model: str = "",
    response_model_include: list[str] = [],
    response_model_exclude: list[str] = [],
    response_model_exclude_unset: bool = false,
    response_model_exclude_defaults: bool = false,
    response_model_exclude_none: bool = false,
    response_class: str = "",
    responses: Json = JsonNull,
    dependencies: list[Dep] = [],
    params: list[ParamSpec] = [],
) -> RouteSpec:
    """A POST route.

    template: the path, then the query parameters.
    handler: the handler function.
    status: the status of a success (FastAPI's `status_code`).
    headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
    cookies: the cookie parameters.
    tags: the operation's tags (OpenAPI).
    summary: the operation's summary (OpenAPI; the handler's name by default).
    description: the operation's description (OpenAPI; the handler's docstring by default).
    response_description: the success response's description (OpenAPI).
    deprecated: whether the operation is deprecated (OpenAPI).
    include_in_schema: whether the operation is in the OpenAPI document.
    operation_id: the operation id (OpenAPI; FastAPI's by default).
    response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
    response_model_include: the only fields of the response kept (top level; [] keeps them all).
    response_model_exclude: fields of the response dropped (top level).
    response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
    response_model_exclude_defaults: drop the fields equal to their defaults.
    response_model_exclude_none: drop the fields that are null.
    response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
    responses: further responses (OpenAPI's `responses`, by status).
    dependencies: the dependencies run before the handler.
    params: settings of single parameters (`param`).
    returns: the route, for `app.add` (or a router's).
    """
    return RouteSpec(
        "POST",
        template,
        type_desc(handler),
        fn_addr(handler),
        status,
        headers.clone(),
        cookies.clone(),
        Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()),
        OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class),
        dependencies.clone(),
        params.clone(),
    )

def put[H](
    template: str,
    handler: H,
    status: int = 200,
    headers: list[str] = [],
    cookies: list[str] = [],
    tags: list[str] = [],
    summary: str = "",
    description: str = "",
    response_description: str = "Successful Response",
    deprecated: bool = false,
    include_in_schema: bool = true,
    operation_id: str = "",
    response_model: str = "",
    response_model_include: list[str] = [],
    response_model_exclude: list[str] = [],
    response_model_exclude_unset: bool = false,
    response_model_exclude_defaults: bool = false,
    response_model_exclude_none: bool = false,
    response_class: str = "",
    responses: Json = JsonNull,
    dependencies: list[Dep] = [],
    params: list[ParamSpec] = [],
) -> RouteSpec:
    """A PUT route.

    template: the path, then the query parameters.
    handler: the handler function.
    status: the status of a success (FastAPI's `status_code`).
    headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
    cookies: the cookie parameters.
    tags: the operation's tags (OpenAPI).
    summary: the operation's summary (OpenAPI; the handler's name by default).
    description: the operation's description (OpenAPI; the handler's docstring by default).
    response_description: the success response's description (OpenAPI).
    deprecated: whether the operation is deprecated (OpenAPI).
    include_in_schema: whether the operation is in the OpenAPI document.
    operation_id: the operation id (OpenAPI; FastAPI's by default).
    response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
    response_model_include: the only fields of the response kept (top level; [] keeps them all).
    response_model_exclude: fields of the response dropped (top level).
    response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
    response_model_exclude_defaults: drop the fields equal to their defaults.
    response_model_exclude_none: drop the fields that are null.
    response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
    responses: further responses (OpenAPI's `responses`, by status).
    dependencies: the dependencies run before the handler.
    params: settings of single parameters (`param`).
    returns: the route, for `app.add` (or a router's).
    """
    return RouteSpec(
        "PUT",
        template,
        type_desc(handler),
        fn_addr(handler),
        status,
        headers.clone(),
        cookies.clone(),
        Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()),
        OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class),
        dependencies.clone(),
        params.clone(),
    )

def patch[H](
    template: str,
    handler: H,
    status: int = 200,
    headers: list[str] = [],
    cookies: list[str] = [],
    tags: list[str] = [],
    summary: str = "",
    description: str = "",
    response_description: str = "Successful Response",
    deprecated: bool = false,
    include_in_schema: bool = true,
    operation_id: str = "",
    response_model: str = "",
    response_model_include: list[str] = [],
    response_model_exclude: list[str] = [],
    response_model_exclude_unset: bool = false,
    response_model_exclude_defaults: bool = false,
    response_model_exclude_none: bool = false,
    response_class: str = "",
    responses: Json = JsonNull,
    dependencies: list[Dep] = [],
    params: list[ParamSpec] = [],
) -> RouteSpec:
    """A PATCH route.

    template: the path, then the query parameters.
    handler: the handler function.
    status: the status of a success (FastAPI's `status_code`).
    headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
    cookies: the cookie parameters.
    tags: the operation's tags (OpenAPI).
    summary: the operation's summary (OpenAPI; the handler's name by default).
    description: the operation's description (OpenAPI; the handler's docstring by default).
    response_description: the success response's description (OpenAPI).
    deprecated: whether the operation is deprecated (OpenAPI).
    include_in_schema: whether the operation is in the OpenAPI document.
    operation_id: the operation id (OpenAPI; FastAPI's by default).
    response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
    response_model_include: the only fields of the response kept (top level; [] keeps them all).
    response_model_exclude: fields of the response dropped (top level).
    response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
    response_model_exclude_defaults: drop the fields equal to their defaults.
    response_model_exclude_none: drop the fields that are null.
    response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
    responses: further responses (OpenAPI's `responses`, by status).
    dependencies: the dependencies run before the handler.
    params: settings of single parameters (`param`).
    returns: the route, for `app.add` (or a router's).
    """
    return RouteSpec(
        "PATCH",
        template,
        type_desc(handler),
        fn_addr(handler),
        status,
        headers.clone(),
        cookies.clone(),
        Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()),
        OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class),
        dependencies.clone(),
        params.clone(),
    )

def delete[H](
    template: str,
    handler: H,
    status: int = 200,
    headers: list[str] = [],
    cookies: list[str] = [],
    tags: list[str] = [],
    summary: str = "",
    description: str = "",
    response_description: str = "Successful Response",
    deprecated: bool = false,
    include_in_schema: bool = true,
    operation_id: str = "",
    response_model: str = "",
    response_model_include: list[str] = [],
    response_model_exclude: list[str] = [],
    response_model_exclude_unset: bool = false,
    response_model_exclude_defaults: bool = false,
    response_model_exclude_none: bool = false,
    response_class: str = "",
    responses: Json = JsonNull,
    dependencies: list[Dep] = [],
    params: list[ParamSpec] = [],
) -> RouteSpec:
    """A DELETE route.

    template: the path, then the query parameters.
    handler: the handler function.
    status: the status of a success (FastAPI's `status_code`).
    headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
    cookies: the cookie parameters.
    tags: the operation's tags (OpenAPI).
    summary: the operation's summary (OpenAPI; the handler's name by default).
    description: the operation's description (OpenAPI; the handler's docstring by default).
    response_description: the success response's description (OpenAPI).
    deprecated: whether the operation is deprecated (OpenAPI).
    include_in_schema: whether the operation is in the OpenAPI document.
    operation_id: the operation id (OpenAPI; FastAPI's by default).
    response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
    response_model_include: the only fields of the response kept (top level; [] keeps them all).
    response_model_exclude: fields of the response dropped (top level).
    response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
    response_model_exclude_defaults: drop the fields equal to their defaults.
    response_model_exclude_none: drop the fields that are null.
    response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
    responses: further responses (OpenAPI's `responses`, by status).
    dependencies: the dependencies run before the handler.
    params: settings of single parameters (`param`).
    returns: the route, for `app.add` (or a router's).
    """
    return RouteSpec(
        "DELETE",
        template,
        type_desc(handler),
        fn_addr(handler),
        status,
        headers.clone(),
        cookies.clone(),
        Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()),
        OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class),
        dependencies.clone(),
        params.clone(),
    )

class App:
    """A web application: its routes, its hooks and its metadata.

    title: the OpenAPI title.
    version: the OpenAPI version.
    description: the OpenAPI description.
    summary: the OpenAPI summary.
    terms_of_service: the OpenAPI terms of service (a URL).
    contact: the OpenAPI contact object (name, url, email).
    license_info: the OpenAPI license object (name, url or identifier).
    openapi_tags: the tags' descriptions (OpenAPI's top-level `tags`).
    openapi_url: where the OpenAPI document is served ("": nowhere, and
        no docs).
    docs_url: where Swagger UI is served ("": nowhere).
    redoc_url: where ReDoc is served ("": nowhere).
    swagger_ui_oauth2_redirect_url: Swagger UI's OAuth2 redirect page
        ("": none).
    routes: the registered routes.
    errors: the registrations that failed (`run` refuses to start, a
        request answers 500, while there is one).
    before: hooks run before routing; one that returns a response
        answers the request.
    after: hooks run on every response, in order.
    cors: the CORS policy (none: no CORS headers).
    limits: the request size limits.
    providers: the dependencies, built (`provide`, and the routes'
        `dependencies`).
    provided: each provider's result type (its spelling), "" for a
        route's dependency (run, its result unused).
    handlers: the exception handlers: the exception's class name and the
        handler's box address.
    dependencies: dependencies every route runs first (FastAPI's
        `FastAPI(dependencies=...)`).
    mounts: the directories served under a path (`mount`).
    dep_keys: each provider's identity ("" for one provided by type).
    startup: what runs before the server takes requests (`on_event`).
    shutdown: what runs when it stops.
    middlewares: the HTTP middlewares (`middleware`), the last added
        outermost.
    openapi_text: the OpenAPI document's text, made once when the app
        starts serving (`run`: its routes are fixed from then on); ""
        before (a TestClient's app makes it per request).
    """
    title: str = "FastAPI"
    version: str = "0.1.0"
    description: str = ""
    summary: str = ""
    terms_of_service: str = ""
    contact: Json = JsonNull
    license_info: Json = JsonNull
    openapi_tags: Json = JsonNull
    openapi_url: str = "/openapi.json"
    docs_url: str = "/docs"
    redoc_url: str = "/redoc"
    swagger_ui_oauth2_redirect_url: str = "/docs/oauth2-redirect"
    routes: list[Route] = []
    errors: list[str] = []
    before: list[fn(Request) -> Option[Response]] = []
    after: list[fn(Request, Response) -> Response] = []
    cors: Option[Cors] = None
    limits: Limits = Limits()
    providers: list[Route] = []
    provided: list[str] = []
    handlers: list[(str, int)] = []
    dependencies: list[Dep] = []
    mounts: list[(str, StaticFiles)] = []
    dep_keys: list[str] = []
    startup: list[fn()] = []
    shutdown: list[fn()] = []
    middlewares: list[fn(Request, fn(Request) -> Response) -> Response] = []
    openapi_text: str = ""

    def add(var self, spec: own RouteSpec):
        """Register a route (`app.add(get("/users/{id}", get_user))`); a
        route that does not line up with its handler is recorded in
        `errors`.

        spec: the route, from `get`, `post`, `put`, `patch` or `delete`.
        """
        try:
            var deps = self.dependencies.clone()
            for d in spec.dependencies:
                deps.append(d.clone())
            var named = self.named_deps(spec.params)
            var r = build_route(
                spec.method,
                spec.template,
                spec.desc,
                spec.handler,
                spec.status,
                spec.headers,
                spec.cookies,
                spec.op,
                spec.out,
                spec.params,
                self.provided,
                named,
            )
            for d in deps:
                r.pre.append(self.register(d))
            self.routes.append(r)
        except ValueError as e:
            self.errors.append(spec.method + " " + spec.template + ": " + e.message())

    def provide(var self, d: own Dep):
        """Provide a dependency: every handler parameter of its result type
        (registered after this) receives its result, computed once a
        request (`app.provide(dep(get_db))`; FastAPI's `Depends`, by type).

        d: the dependency.
        """
        try:
            var named = self.named_deps(d.params)
            var pr = build_dep(d, self.provided, named)
            # a dependency with `yield` provides its items' type
            var t = pr.result_type.args[0].spell() if pr.result_type.kind == "iterator" else pr.result_type.spell()
            if self.provided.contains(t):
                raise ValueError(f"a dependency already provides {t}")
            self.providers.append(pr)
            self.provided.append(t)
        except ValueError as e:
            self.errors.append("provide " + fn_name(d.handler) + ": " + e.message())

    def get[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A GET route (HEAD is answered by it too), registered: `app.get(...)` is `app.add(get(...))`.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.add(
            RouteSpec("GET", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def post[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A POST route, registered: `app.post(...)` is `app.add(post(...))`.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.add(
            RouteSpec("POST", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def put[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A PUT route, registered: `app.put(...)` is `app.add(put(...))`.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.add(
            RouteSpec("PUT", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def patch[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A PATCH route, registered: `app.patch(...)` is `app.add(patch(...))`.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.add(
            RouteSpec("PATCH", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def delete[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A DELETE route, registered: `app.delete(...)` is `app.add(delete(...))`.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.add(
            RouteSpec("DELETE", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    # end of App's route methods

    def named_deps(var self, specs: list[ParamSpec]) -> list[(str, int)] throws ValueError:
        """The dependencies parameters name (`param(name, depends = ...)`),

        specs: the parameters' settings.
        registered: each parameter's name and its provider. [not a parameter]
        returns: them.
        throws ValueError: a dependency does not line up.
        """
        var out: list[(str, int)] = []
        for sp in specs:
            if len(sp.depends) > 0:
                out.append((sp.name, self.register(sp.depends[0])))
        return out

    def register(var self, d: Dep) -> int throws ValueError:
        """A dependency's provider, registered once (FastAPI caches a
        dependency a request: the same function with the same settings is
        one provider), its sub-dependencies first.

        d: the dependency.
        returns: its index in the providers.
        throws ValueError: it does not line up.
        """
        var key = str(d.handler) + " " + d.template + " " + ",".join(d.headers) + " " + ",".join(d.cookies)
        for i in range(len(self.dep_keys)):
            if self.dep_keys[i] == key:
                return i
        var named = self.named_deps(d.params)
        var pr = build_dep(d, self.provided, named)
        self.providers.append(pr)
        self.provided.append("")
        while len(self.dep_keys) < len(self.providers) - 1:
            self.dep_keys.append("")
        self.dep_keys.append(key)
        return len(self.providers) - 1

    def include_router(
        var self,
        router: APIRouter,
        prefix: str = "",
        tags: list[str] = [],
        dependencies: list[Dep] = [],
        responses: Json = JsonNull,
    ):
        """Add a router's routes (FastAPI's `include_router`): the paths
        under this prefix then the router's, the tags, the dependencies
        and the responses this call's first, then the router's, then the
        route's own.

        router: the router.
        prefix: a further prefix.
        tags: further tags.
        dependencies: further dependencies.
        responses: further responses (OpenAPI).
        """
        for spec in router.specs:
            var s = spec.clone()
            s.template = prefix + router.prefix + spec.template
            var ts = tags.clone()
            for t in router.tags:
                ts.append(t)
            for t in spec.op.tags:
                ts.append(t)
            s.op.tags = ts
            var ds = dependencies.clone()
            for d in router.dependencies:
                ds.append(d.clone())
            for d in spec.dependencies:
                ds.append(d.clone())
            s.dependencies = ds
            s.op.responses = merged(merged(responses, router.responses), spec.op.responses)
            self.add(s)

    def mount(var self, path: str, files: StaticFiles):
        """Serve a directory's files under a path (Starlette's `mount` of
        `StaticFiles`): `GET /static/a.txt` is `static/a.txt`.

        path: the path (`/static`).
        files: the directory.
        """
        self.mounts.append((path, StaticFiles(files.directory)))

    def on_event(var self, event: str, hook: fn()):
        """Run a function when the server starts or stops (FastAPI's
        `@app.on_event("startup")`, a lifespan's two halves).

        event: "startup" or "shutdown".
        hook: the function.
        """
        if event == "startup":
            self.startup.append(hook)
        elif event == "shutdown":
            self.shutdown.append(hook)
        else:
            self.errors.append(f"on_event: no event `{event}` (startup, shutdown)")

    def middleware(var self, m: fn(Request, fn(Request) -> Response) -> Response):
        """Add an HTTP middleware (FastAPI's `@app.middleware("http")`): it
        gets the request and `call_next`, which answers it (the next
        middleware, then the app), and returns the response to send. The
        last added runs first.

        m: the middleware.
        """
        self.middlewares.append(m)

    def exception_handler[H](var self, handler: H):
        """Answer an exception with a handler (FastAPI's
        `@app.exception_handler(E)`): the handler's type names the
        exception, `fn(Request, E) -> Response`. `HTTPException` takes
        Starlette's 404 and 405 too; `RequestValidationError` a request
        that does not validate.

        handler: the handler.
        """
        try:
            var ts = parse_type_desc(type_desc(handler))
            var ok = ts.root.kind == "fn" and len(ts.root.args) == 3 and ts.root.args[0].name == "Request" and ts.root.args[2].name == "Response"
            if not ok:
                raise ValueError("an exception handler is a fn(Request, E) -> Response")
            self.handlers.append((short_name(ts.root.args[1].name), fn_addr(handler)))
        except ValueError as e:
            self.errors.append(
                "exception_handler " + fn_name(fn_addr(handler)) + ": " + e.message(),
            )

    def handler_for(self, name: str) -> int:
        """The handler of an exception class, if one is registered.

        name: the exception's class name.
        returns: its box address, 0 for none.
        """
        for h in self.handlers:
            if h[0] == short_name(name):
                return h[1]
        return 0

    def http_error(
        self,
        req: Request,
        status: int,
        detail: str,
        headers: dict[str, str] = {},
    ) -> Response:
        """An HTTP error's answer: the `HTTPException` handler's, else
        `{"detail": detail}` with the status.

        req: the request.
        status: the status.
        detail: the message.
        headers: further headers.
        returns: the response.
        """
        var h = self.handler_for("HTTPException")
        if h != 0:
            return call_exception_handler(
                h,
                req,
                jbox(HTTPException(status, detail, headers.clone())),
            )
        return http_exception_handler(req, HTTPException(status, detail, headers.clone()))

    def use_before(var self, hook: fn(Request) -> Option[Response]):
        """Add a hook run before routing (a middleware): returning a
        response answers the request without a handler.

        hook: the hook.
        """
        self.before.append(hook)

    def use_after(var self, hook: fn(Request, Response) -> Response):
        """Add a hook run on every response (a middleware): it returns the
        response to send.

        hook: the hook.
        """
        self.after.append(hook)

    def use_cors(var self, policy: own Cors = Cors()):
        """Answer cross-origin requests (preflights included) per a policy.

        policy: the origins, methods and headers allowed.
        """
        self.cors = Some(move policy)

    def openapi(self) -> Json:
        """The OpenAPI 3.1 document.

        returns: it.
        """
        var info: dict[str, Json] = {"title": JsonStr(self.title)}
        if self.summary != "":
            info["summary"] = JsonStr(self.summary)
        if self.description != "":
            info["description"] = JsonStr(self.description)
        if self.terms_of_service != "":
            info["termsOfService"] = JsonStr(self.terms_of_service)
        match self.contact:
            case JsonNull:
                pass
            case _:
                info["contact"] = self.contact.clone()
        match self.license_info:
            case JsonNull:
                pass
            case _:
                info["license"] = self.license_info.clone()
        info["version"] = JsonStr(self.version)
        return openapi_doc(JsonObject(info), self.routes, self.providers, self.openapi_tags)

    def dispatch(self, req: Request) -> Response:
        """Answer one request: hooks, routing, validation, the handler,
        then the after hooks and CORS.

        req: the request.
        returns: the response.
        """
        var res = self.through(req, len(self.middlewares))
        for hook in self.after:
            res = hook(req, res)
        match self.cors:
            case Some(c):
                res = cors_headers(c, req, res)
            case None:
                pass
        return res

    def through(self, req: Request, k: int) -> Response:
        """A request through the first k middlewares (the k-th outermost),
        then the app.

        req: the request.
        k: how many middlewares remain.
        returns: the response.
        """
        if k == 0:
            return self.answer(req)
        var m = self.middlewares[k - 1]
        return m(req, lambda r: self.through(r, k - 1))

    def answer(self, req: Request) -> Response:
        """The response before the after hooks.

        req: the request.
        returns: the response.
        """
        if len(self.errors) > 0:
            return detail_response(500, "the app has bad routes: " + "; ".join(self.errors))
        match self.cors:
            case Some(c):
                if req.method == "OPTIONS" and req.header("origin") != "" and req.header("access-control-request-method") != "":
                    return preflight(c, req)
            case None:
                pass
        for hook in self.before:
            match hook(req):
                case Some(r):
                    return r
                case None:
                    pass
        if self.openapi_url != "" and (req.method == "GET" or req.method == "HEAD"):
            if req.path == self.openapi_url:
                if self.openapi_text != "":
                    return Response(200, self.openapi_text.clone(), "application/json", {})
                return json_response(self.openapi())
            if self.docs_url != "" and req.path == self.docs_url:
                return html_response(
                    docs_page(self.title, self.openapi_url, self.swagger_ui_oauth2_redirect_url),
                )
            if self.docs_url != "" and self.swagger_ui_oauth2_redirect_url != "" and req.path == self.swagger_ui_oauth2_redirect_url:
                return html_response(oauth2_redirect_page())
            if self.redoc_url != "" and req.path == self.redoc_url:
                return html_response(redoc_page(self.title, self.openapi_url))
        for mt in self.mounts:
            if req.path.starts_with(mt[0] + "/"):
                return static_file(
                    self,
                    req,
                    mt[1].directory,
                    req.path.byte_slice(mt[0].byte_len() + 1, req.path.byte_len()),
                )
        var method = "GET" if req.method == "HEAD" else req.method
        var allowed: list[str] = []
        for r in self.routes:
            match match_path(r.segments, req.path):
                case Some(values):
                    if r.method == method:
                        return call_route(self, r, req, values)
                    if not allowed.contains(r.method):
                        allowed.append(r.method)
                case None:
                    pass
        if len(allowed) > 0:
            return self.http_error(req, 405, "Method Not Allowed", {"allow": ", ".join(allowed)})
        # Starlette's redirect_slashes: the same path with or without its
        # trailing slash, when a route has that one
        if req.path != "/":
            var other = req.path.byte_slice(0, req.path.byte_len() - 1) if req.path.ends_with("/") else req.path + "/"
            for r in self.routes:
                if match_path(r.segments, other).is_some():
                    var url = "http://" + req.header("host") + other
                    if req.query != "":
                        url += "?" + req.query
                    var res = Response(307, "", "", {})
                    res.headers["location"] = url
                    return res
        return self.http_error(req, 404, "Not Found")

    def check(self) throws ValueError:
        """Fail when a registration failed.

        throws ValueError: the failed registrations.
        """
        if len(self.errors) > 0:
            raise ValueError("bad routes: " + "; ".join(self.errors))

    def run(own self, host: str = "127.0.0.1", port: int = 8000) throws IoError, ValueError:
        """Serve the app (blocking): listen, then serve the connections
        concurrently on one event loop (see `serve`).

        host: the interface.
        port: the port (0 picks a free one).
        throws IoError: the port cannot be listened on.
        throws ValueError: a route failed to register.
        """
        self.check()
        for hook in self.startup:
            hook()
        var l = listen(host, port)?
        if self.openapi_url != "":
            self.openapi_text = json_dumps(self.openapi(), ensure_ascii = false, separators = (",", ":"))
        print(f"{self.title} {self.version} on http://{host}:{l.port()} (docs: /docs)")
        block_on(serve(Arc(move self), l))

class APIRouter:
    """Routes registered apart, to include in an app (FastAPI's
    `APIRouter`): `app.include_router(router)` adds them under its prefix,
    with its tags, dependencies and responses.

    prefix: the paths' prefix (`/items`).
    tags: the routes' tags, before their own.
    dependencies: the routes' dependencies, before their own.
    responses: further responses (OpenAPI), under the routes' own.
    specs: the routes.
    """
    prefix: str = ""
    tags: list[str] = []
    dependencies: list[Dep] = []
    responses: Json = JsonNull
    specs: list[RouteSpec] = []

    def get[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A GET route (HEAD is answered by it too), added to the router.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.specs.append(
            RouteSpec("GET", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def post[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A POST route, added to the router.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.specs.append(
            RouteSpec("POST", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def put[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A PUT route, added to the router.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.specs.append(
            RouteSpec("PUT", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def patch[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A PATCH route, added to the router.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.specs.append(
            RouteSpec("PATCH", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    def delete[H](
        var self,
        template: str,
        handler: H,
        status: int = 200,
        headers: list[str] = [],
        cookies: list[str] = [],
        tags: list[str] = [],
        summary: str = "",
        description: str = "",
        response_description: str = "Successful Response",
        deprecated: bool = false,
        include_in_schema: bool = true,
        operation_id: str = "",
        response_model: str = "",
        response_model_include: list[str] = [],
        response_model_exclude: list[str] = [],
        response_model_exclude_unset: bool = false,
        response_model_exclude_defaults: bool = false,
        response_model_exclude_none: bool = false,
        response_class: str = "",
        responses: Json = JsonNull,
        dependencies: list[Dep] = [],
        params: list[ParamSpec] = [],
    ):
        """A DELETE route, added to the router.

        template: the path, then the query parameters.
        handler: the handler function.
        status: the status of a success (FastAPI's `status_code`).
        headers: the header parameters (a handler parameter's name with `-` for `_`, or as `param` aliases it).
        cookies: the cookie parameters.
        tags: the operation's tags (OpenAPI).
        summary: the operation's summary (OpenAPI; the handler's name by default).
        description: the operation's description (OpenAPI; the handler's docstring by default).
        response_description: the success response's description (OpenAPI).
        deprecated: whether the operation is deprecated (OpenAPI).
        include_in_schema: whether the operation is in the OpenAPI document.
        operation_id: the operation id (OpenAPI; FastAPI's by default).
        response_model: the response's type when it is not the handler's result (`type_desc(UserOut)`): the result is sent as that type, its other fields dropped.
        response_model_include: the only fields of the response kept (top level; [] keeps them all).
        response_model_exclude: fields of the response dropped (top level).
        response_model_exclude_unset: drop the fields the result did not set (a `Json` result's absent keys).
        response_model_exclude_defaults: drop the fields equal to their defaults.
        response_model_exclude_none: drop the fields that are null.
        response_class: the success response's media type when it is not JSON (`"text/html"`, `"text/plain"`): a `str` result is sent as it is.
        responses: further responses (OpenAPI's `responses`, by status).
        dependencies: the dependencies run before the handler.
        params: settings of single parameters (`param`).
        """
        self.specs.append(
            RouteSpec("DELETE", template, type_desc(handler), fn_addr(handler), status, headers.clone(), cookies.clone(), Op(tags.clone(), summary, description, response_description, deprecated, include_in_schema, operation_id, responses.clone()), OutSpec(response_model, response_model_include.clone(), response_model_exclude.clone(), response_model_exclude_unset, response_model_exclude_defaults, response_model_exclude_none, response_class), dependencies.clone(), params.clone()),
        )

    # end of APIRouter's methods

@clone
class StaticFiles:
    """A directory served as it is (Starlette's `StaticFiles`):
    `app.mount("/static", StaticFiles("static"))`.

    directory: the directory.
    """
    directory: str

def merged(a: Json, b: Json) -> Json:
    """Two JSON objects merged, b's members over a's.

    a: the first (null: none).
    b: the second (null: none).
    returns: the merged object, null when both are.
    """
    match a:
        case JsonObject(xs):
            match b:
                case JsonObject(ys):
                    var out: dict[str, Json] = {}
                    for k in xs:
                        if not ys.contains(k):
                            out[k] = xs[k].clone()
                    for k in ys:
                        out[k] = ys[k].clone()
                    return JsonObject(out)
                case _:
                    return a.clone()
        case _:
            return b.clone()

def static_file(app: App, req: Request, directory: str, rel: str) -> Response:
    """A static file's response (Starlette's: its bytes with the type its
    extension gives, 404 when absent; no way out of the directory).

    app: the app (its HTTP error answer).
    req: the request.
    directory: the directory.
    rel: the file's path in it (still encoded).
    returns: the response.
    """
    var path = url_decode(rel)
    if path.contains("..") or path.starts_with("/") or req.method != "GET" and req.method != "HEAD":
        return app.http_error(req, 404, "Not Found")
    match read_file(directory + "/" + path):
        case Ok(text):
            return Response(200, text, media_type(path), {})
        case Err(e):
            return app.http_error(req, 404, "Not Found")

def media_type(path: str) -> str:
    """A file's media type by its extension (Python's mimetypes for the
    common ones; text with its charset).

    path: the file's path.
    returns: the type.
    """
    var dot = path.find(".")
    var ext = ""
    while dot >= 0:
        ext = path.byte_slice(dot + 1, path.byte_len()).lower()
        dot = path.find_from(".", dot + 1)
    match ext:
        case "txt":
            return "text/plain; charset=utf-8"
        case "html":
            return "text/html; charset=utf-8"
        case "css":
            return "text/css; charset=utf-8"
        case "js":
            return "text/javascript; charset=utf-8"
        case "json":
            return "application/json"
        case "png":
            return "image/png"
        case "jpg":
            return "image/jpeg"
        case "svg":
            return "image/svg+xml"
        case _:
            return "application/octet-stream"

def dashed(s: str) -> str:
    """A name with its underscores as dashes.

    s: the name.
    returns: it.
    """
    return s.replace("_", "-")

def detail_response(status: int, detail: str) -> Response:
    """`{"detail": detail}` with a status.

    status: the status.
    detail: the message.
    returns: the response.
    """
    return json_response(JsonObject({"detail": JsonStr(detail)}), status)

def scalar_ok(t: TType, ts: TypeSet) -> bool:
    """Whether a request's text can hold a value of t (a number, a bool,
    a string, a character, an enum of unit variants).

    t: the type.
    ts: the classes and enums.
    returns: it.
    """
    match t.kind:
        case "int":
            return true
        case "float":
            return true
        case "bool":
            return true
        case "str":
            return true
        case "char":
            return true
        case "class":
            # a URL, an e-mail address, a UUID, a date or a time: text
            return rich_kind(t.name) != "" or date_kind(t.name) != ""
        case "enum":
            match ts.enums.get(t.name):
                case Some(e):
                    for v in e.variants:
                        if len(v[1]) > 0:
                            return false
                    return true
                case None:
                    return false
        case _:
            return false

def build_dep(d: Dep, provided: list[str], named: list[(str, int)]) -> Route throws ValueError:
    """A dependency's route: its function's parameters lined up with its
    template, headers and cookies, and the dependencies provided so far.

    d: the dependency.
    provided: the result types provided so far.
    named: its parameters' dependencies by name.
    returns: the route.
    throws ValueError: they do not line up.
    """
    if d.template != "" and not d.template.starts_with("?"):
        raise ValueError(f"a dependency's template gives query parameters only (`?q&skip=0`), not `{d.template}`")
    var r = build_route(
        "",
        "/" + d.template,
        d.desc,
        d.handler,
        200,
        d.headers,
        d.cookies,
        Op(),
        OutSpec(),
        d.params,
        provided,
        named,
    )
    r.security = d.security.clone()
    match d.security:
        case JsonNull:
            pass
        case _:
            for i in range(len(r.params)):
                r.params[i].security = true
    return r

def build_route(
    method: str,
    template: str,
    desc: str,
    handler: int,
    status: int,
    headers: list[str],
    cookies: list[str],
    op: Op,
    shaping: OutSpec,
    specs: list[ParamSpec],
    provided: list[str],
    named: list[(str, int)] = [],
) -> Route throws ValueError:
    """A route: the template's parameters matched to the handler's by
    name (FastAPI's: a path parameter, a query parameter, a header with
    `-` for `_`, a cookie; `param(name, alias = ...)` names it otherwise
    in the request), a parameter of a provided type to its dependency,
    a `Request` to the request, and the others to the body.

    method: the HTTP method.
    template: the template.
    desc: the handler's type description.
    handler: the handler's box address.
    status: the status of a success.
    headers: the header parameters.
    cookies: the cookie parameters.
    op: the options OpenAPI reads.
    shaping: how the result becomes the response.
    specs: single parameters' settings.
    provided: the result types the app's dependencies provide (a
        parameter of one of them is that dependency's result).
    named: dependencies by parameter name (`param(name, depends = ...)`).
    returns: the route.
    throws ValueError: the template and the handler do not line up.
    """
    var ts = parse_type_desc(desc)
    if ts.root.kind != "fn":
        raise ValueError("the handler is not a function")
    var n = len(ts.root.args) - 1
    var ret = ts.root.args[n]
    var parsed = parse_template(template)
    var names: list[(str, str)] = []
    for s in parsed[1]:
        if s.kind != "lit":
            names.append((s.text, "path"))
    for q in parsed[2]:
        names.append((q[0], "query"))
    for h in headers:
        names.append((h.lower(), "header"))
    for c in cookies:
        names.append((c, "cookie"))
    var used: list[bool] = [false for x in names]
    var pnames = fn_param_names(handler)
    var pdefs: list[Json] = []
    var dtext = fn_param_defaults(handler)
    if dtext != "":
        match json_loads(dtext):
            case JsonArray(xs):
                pdefs = xs.clone()
            case _:
                pass
    var pcons: list[Json] = []
    var ctext = fn_param_constraints(handler)
    if ctext != "":
        match json_loads(ctext):
            case JsonArray(xs):
                pcons = xs.clone()
            case _:
                pass
    for sp in specs:
        if not pnames.contains(sp.name):
            raise ValueError(f"`param(\"{sp.name}\")`: the handler has no parameter `{sp.name}`")
    var params: list[Param] = []
    var has_request = false
    var bodies = 0
    for j in range(n):
        var t = ts.root.args[j]
        var pname = pnames[j] if j < len(pnames) else "arg"
        var wire = pname
        var hidden = false
        var embed = false
        var oex = JsonNull
        var after: list[int] = []
        for sp in specs:
            if sp.name == pname:
                for va in sp.after:
                    after.append(va.handler)
                if sp.alias != "":
                    wire = sp.alias
                hidden = not sp.include_in_schema
                embed = sp.embed
                oex = sp.openapi_examples.clone()
        var di = -1
        for x in range(len(provided)):
            if provided[x] != "" and provided[x] == t.spell():
                di = x
        for nd in named:
            if nd[0] == pname:
                di = nd[1]
        if di >= 0:
            params.append(Param(pname, "dep", "", false, t.clone(), [], di))
            continue
        var model_source = ""
        var underscores = true
        for sp in specs:
            if sp.name == pname:
                model_source = sp.source
                underscores = sp.convert_underscores
        var ut = t.args[0] if t.kind == "option" or t.kind == "list" else t
        if model_source == "" and ut.kind == "class" and short_name(ut.name) == "UploadFile":
            model_source = "file"
        var form_union = model_source == "form" and ut.kind == "enum" and is_union_type(ut, ts)
        if model_source == "file" or model_source == "form" and not (ut.kind == "class" and rich_kind(ut.name) == "" and date_kind(ut.name) == "") and not form_union:
            # a form field or a file, from the body's form
            var fp = Param(wire, model_source, "", false, t.clone(), [])
            fp.pyname = pname
            fp.hidden = hidden
            if j < len(pdefs):
                match pdefs[j]:
                    case JsonArray(d):
                        if len(d) == 1:
                            fp.has_value_default = true
                            fp.value_default = d[0].clone()
                    case _:
                        pass
            if j < len(pcons):
                fp.cons = pcons[j].clone()
            params.append(fp)
            continue
        if model_source != "":
            # a parameter model: the class's fields from that source
            var mt = t.args[0] if t.kind == "option" else t
            if mt.kind != "class" and not form_union or not ["query", "header", "cookie", "form"].contains(model_source):
                raise ValueError(f"`param(\"{pname}\", source = \"{model_source}\")`: a parameter model is a class from \"query\", \"header\", \"cookie\" or \"form\"")
            var mp = Param(pname, model_source, "", false, t.clone(), [])
            mp.pyname = pname
            mp.model = true
            mp.convert_underscores = underscores
            mp.hidden = hidden
            params.append(mp)
            continue
        var k = -1
        for x in range(len(names)):
            if not used[x] and (names[x][0] == wire or names[x][1] == "header" and names[x][0] == dashed(wire).lower()):
                k = x
                break
        if k >= 0:
            used[k] = true
            var name = names[k][0]
            var source = names[k][1]
            var dflt = ""
            var has = false
            var dflts: list[str] = []
            if source == "query":
                for q in parsed[2]:
                    if q[0] == name:
                        has = q[1]
                        dflts = q[2].clone()
                        if len(dflts) > 0:
                            dflt = dflts[0]
            var inner = t
            if t.kind == "option" and source != "path":
                inner = t.args[0]
            var lists = source == "query" or source == "header"
            if (inner.kind == "list" or inner.kind == "set") and lists:
                inner = inner.args[0]
            if not scalar_ok(inner, ts) and not is_any(inner, ts):
                raise ValueError(f"{source} parameter `{name}` cannot be a {t.spell()}: a {source} parameter is a number, a bool, a string, a char, a unit enum or Json (any)" + (", an Option of one" if source != "path" else "") + (", or a list or a set of one (an Option of one)" if lists else ""))
            var p = Param(name, source, dflt, has, t.clone(), dflts.clone())
            if not has and j < len(pdefs):
                # the handler's own default (`skip: int = 0`)
                match pdefs[j]:
                    case JsonArray(d):
                        if len(d) == 1:
                            p.has_value_default = true
                            p.value_default = d[0].clone()
                    case _:
                        pass
            p.pyname = pname
            p.hidden = hidden
            p.openapi_examples = oex.clone()
            p.after = after.clone()
            if j < len(pcons):
                p.cons = pcons[j].clone()
            if has:
                var errs: list[FieldError] = []
                var v = text_value(p, dflts, ts, errs)
                release_box(v)
                if len(errs) > 0:
                    raise ValueError(f"query parameter `{name}`: the default `{dflt}`: {errs[0].msg}")
            params.append(p)
            continue
        if t.kind == "class" and short_name(t.name) == "BackgroundTasks":
            params.append(Param(pname, "background", "", false, t.clone(), []))
            continue
        if t.kind == "class" and t.name == "Request" and not has_request:
            params.append(Param("request", "request", "", false, t.clone(), []))
            has_request = true
            continue
        # the handler's own name for it (OpenAPI's title of a body that
        # is not a model; an embedded body's member)
        var bp = Param(wire, "body", "", false, t.clone(), [])
        bp.pyname = pname
        bp.embed = embed
        bp.openapi_examples = oex.clone()
        if j < len(pcons):
            bp.cons = pcons[j].clone()
        params.append(bp)
        bodies += 1
    for x in range(len(names)):
        if not used[x]:
            raise ValueError(f"{names[x][1]} parameter `{names[x][0]}`: the handler has no parameter of that name (its parameters: {', '.join(pnames)})")
    if bodies > 1:
        # several body parameters: each is the body's member of its name
        for i in range(len(params)):
            if params[i].source == "body":
                params[i].embed = true
    var out = ret.clone()
    var out_types = ts.clone()
    if shaping.response_model != "":
        out_types = parse_type_desc(shaping.response_model)
        out = out_types.root.clone()
    var r = Route(
        method,
        template,
        parsed[0],
        path_format(parsed[1]),
        fn_name(handler),
        parsed[1].clone(),
        params,
        ret.clone(),
        handler,
        status,
        op.clone(),
        ts,
        out,
        out_types,
    )
    r.media = shaping.response_class
    r.shaping = shaping.clone()
    return r

def is_any(t: TType, ts: TypeSet) -> bool:
    """Whether a type is std.json's Json (any value: an untyped Python
    parameter, a request's text as a string).

    t: the type.
    ts: the classes and enums.
    returns: it.
    """
    if t.kind != "enum":
        return false
    match ts.enums.get(t.name):
        case Some(e):
            return is_json_enum(e)
        case None:
            return false

def text_value(p: Param, raws: list[str], ts: TypeSet, errs: var list[FieldError]) -> int:
    """A parameter's value from its texts (none given: absent), validated
    as pydantic validates a string (lax: "5" is an int, "yes" a bool).

    p: the parameter.
    raws: its texts (a query parameter's or a header's repetitions).
    ts: the classes and enums.
    errs: the errors.
    returns: the value's box, or 0 with errors recorded.
    """
    var loc = [JsonStr(where(p)), JsonStr(p.name)]
    var t = p.ty
    var inner = t.args[0] if t.kind == "option" else t
    # no value and no default (the handler's, the template's): missing, an
    # Option too (pydantic's: a field without a default is required)
    if len(raws) == 0:
        errs.append(FieldError(loc.clone(), "missing", "Field required", JsonNull, JsonNull))
        return 0
    if inner.kind == "list":
        var items: list[Json] = []
        for r in raws:
            items.append(JsonStr(r))
        var input = JsonArray(items)
        return constrained(decode_json(input, t, ts, loc, errs), p, input, loc, errs)
    var raw = JsonStr(raws[len(raws) - 1])
    return constrained(decode_json(raw, t, ts, loc, errs), p, raw, loc, errs)

def where(p: Param) -> str:
    """A parameter's place in an error's `loc`: its source, "body" for a
    form field or a file.

    p: the parameter.
    returns: it.
    """
    return "body" if p.source == "form" or p.source == "file" else p.source

def default_or(p: Param, raws: list[str], ts: TypeSet, errs: var list[FieldError]) -> int:
    """A parameter's value from its texts, or its handler default when
    the request gives none (as pydantic takes a default: not validated).

    p: the parameter.
    raws: its texts.
    ts: the classes and enums.
    errs: the errors.
    returns: the value's box, or 0 with errors recorded.
    """
    if len(raws) == 0 and p.has_value_default:
        var ignored: list[FieldError] = []
        return decode_json(p.value_default, p.ty, ts, [JsonStr(p.source), JsonStr(p.name)], ignored)
    return text_value(p, raws, ts, errs)

def constrained(v: int, p: Param, input: Json, loc: list[Json], errs: var list[FieldError]) -> int:
    """A decoded value checked against its parameter's constraints.

    v: the value's box (0: it failed already), taken.
    p: the parameter.
    input: the value as given.
    loc: where.
    errs: the errors.
    returns: the value, or 0 (released) when it misses one.
    """
    if v == 0:
        return 0
    if not constrain(v, p.ty, p.cons, input, loc, errs):
        release_box(v)
        return 0
    return v

def error_items(errs: list[FieldError]) -> list[Json]:
    """pydantic's errors as FastAPI lists them (`type`, `loc`, `msg`,
    `input`, `ctx`).

    errs: the errors.
    returns: them.
    """
    match error_json(errs):
        case JsonObject(members):
            match members.get("detail"):
                case Some(JsonArray(xs)):
                    return xs.clone()
                case _:
                    return []
        case _:
            return []

def error_json(errs: list[FieldError]) -> Json:
    """FastAPI's 422 body: `{"detail": [{"type", "loc", "msg", "input",
    "ctx"}, ...]}` (pydantic's errors).

    errs: the errors.
    returns: the body.
    """
    var items: list[Json] = []
    for e in errs:
        var m: dict[str, Json] = {
            "type": JsonStr(e.kind),
            "loc": JsonArray(e.loc.clone()),
            "msg": JsonStr(e.msg),
            "input": e.input.clone(),
        }
        match e.ctx:
            case JsonNull:
                pass
            case _:
                m["ctx"] = e.ctx.clone()
        items.append(JsonObject(m))
    return JsonObject({"detail": JsonArray(items)})

def error_response(app: App, out: CallResult, req: Request, who: str) -> Response:
    """The answer to a call that did not return: its exception's handler
    (`app.exception_handler`), an `HTTPException`'s own answer, else
    Starlette's plain-text 500 (the error on stderr).

    app: the app (its exception handlers).
    out: the call's result.
    req: the request.
    who: what was called ("the handler", "a dependency").
    returns: the response.
    """
    if out.error_name != "panic":
        var h = app.handler_for(out.error_name)
        if h != 0:
            return call_exception_handler(h, req, retain(out.value))
    if out.error_name == "HTTPException":
        var e: HTTPException = cast(out.value)
        return http_exception_handler(req, e.clone())
    if out.error_name == "panic":
        eprint(f"patapi: {req.method} {req.path}: {who} panicked: {out.error_message}")
    else:
        eprint(
            f"patapi: {req.method} {req.path}: {who} raised {out.error_name}: {out.error_message}",
        )
    return text_response("Internal Server Error", 500)

def call_exception_handler(h: int, req: Request, exc: int) -> Response:
    """Call an exception handler.

    h: the handler's box address.
    req: the request.
    exc: the exception's box (taken).
    returns: the handler's response (a 500 when it fails).
    """
    var rq = jbox(req.clone())
    var out = call_typed_catching(h, [rq, exc])
    release_box(rq)
    release_box(exc)
    if not out.ok:
        eprint(
            f"patapi: {req.method} {req.path}: an exception handler raised {out.error_name}: {out.error_message}",
        )
        release_box(out.value)
        return text_response("Internal Server Error", 500)
    var res: Response = cast(out.value)
    var copy = res.clone()
    release_box(out.value)
    return copy

def http_exception_handler(request: Request, exc: HTTPException) -> Response:
    """FastAPI's own answer to an `HTTPException`: `{"detail": ...}` with
    its status and headers (an exception handler may call it).

    request: the request.
    exc: the exception.
    returns: the response.
    """
    var res = detail_response(exc.status, exc.detail)
    if exc.status == 204 or exc.status == 304:
        res = Response(exc.status, "", "", {})
    for k in exc.headers.keys():
        res.headers[k] = exc.headers[k]
    return res

def request_validation_exception_handler(request: Request, exc: RequestValidationError) -> Response:
    """FastAPI's own answer to a request that does not validate: 422 with
    `{"detail": errors}` (an exception handler may call it).

    request: the request.
    exc: the errors.
    returns: the response.
    """
    return json_response(JsonObject({"detail": JsonArray(exc.errors.clone())}), 422)

def request_body_json(req: Request) -> Json:
    """A request's body as JSON, null when it has none or it is not JSON.

    req: the request.
    returns: it.
    """
    if req.body == "" or not is_json_type(req.header("content-type")):
        return JsonNull
    try:
        return json_loads(req.body)
    except ValueError:
        return JsonStr(req.body)

def short_name(name: str) -> str:
    """A class's name without its module.

    name: the name.
    returns: its last part.
    """
    var parts = name.split(".")
    return parts[len(parts) - 1]

def retain(v: int) -> int:
    """Another reference to a box.

    v: the box.
    returns: it.
    """
    return retain_box(v)

class Solving:
    """One request's solving: its parsed parts, the dependencies' results
    (once a request), the errors, and an early answer.

    query: the query parameters.
    cookies: the cookies.
    path_values: the path parameters.
    cache: each dependency's result by provider (0: it failed).
    errs: the validation errors so far.
    early: the answer of a dependency that raised, if one did.
    form: the body's form fields (read once, when a parameter needs it;
        an empty value as no value).
    background: the request's background tasks.
    form_names: the names the form gives, empty values' too.
    gens: the generators of the dependencies with `yield` (their boxes).
    files: the body's files.
    form_read: whether the form was read.
    """
    query: dict[str, list[str]]
    cookies: dict[str, str]
    path_values: dict[str, str]
    cache: dict[int, int]
    errs: list[FieldError]
    early: list[Response]
    form: dict[str, list[str]] = {}
    background: BackgroundTasks = BackgroundTasks()
    form_names: list[str] = []
    gens: list[int] = []
    files: dict[str, list[UploadFile]] = {}
    form_read: bool = false

def run_dep(app: App, i: int, req: Request, s: var Solving) -> int:
    """A dependency's result for this request (computed once): its own
    parameters solved, then the call.

    app: the app.
    i: the provider.
    req: the request.
    s: the solving.
    returns: its result's box (borrowed from the cache), 0 when it failed.
    """
    match s.cache.get(i):
        case Some(v):
            return v
        case None:
            pass
    var n0 = len(s.errs)
    var args = solve(app, app.providers[i], req, s)
    if len(s.early) > 0 or len(s.errs) > n0:
        release_args(app.providers[i], args)
        s.cache[i] = 0
        return 0
    var out = call_typed_catching(app.providers[i].handler, args)
    release_args(app.providers[i], args)
    if out.ok and app.providers[i].result_type.kind == "iterator":
        # a dependency with `yield`: its first item, the generator kept to
        # finish once the handler has answered
        var step = gen_call(out.value, "next")
        if step[0] == "item":
            s.gens.append(out.value)
            s.cache[i] = step[1]
            return step[1]
        release_box(out.value)
        if step[0] == "error":
            s.early.append(error_response(app, error_result(step[1]), req, "a dependency"))
        else:
            eprint(f"patapi: {req.method} {req.path}: a dependency did not yield")
            s.early.append(text_response("Internal Server Error", 500))
        s.cache[i] = 0
        return 0
    if out.ok:
        s.cache[i] = out.value
        return out.value
    s.early.append(error_response(app, out, req, "a dependency"))
    release_box(out.value)
    s.cache[i] = 0
    return 0

def release_args(r: Route, args: list[int]):
    """Release a call's arguments but the dependencies' (the cache holds
    those).

    r: the route.
    args: the arguments.
    """
    for i in range(len(args)):
        if i >= len(r.params) or r.params[i].source != "dep":
            release_box(args[i])

def solve(app: App, r: Route, req: Request, s: var Solving) -> list[int]:
    """A route's arguments, as FastAPI solves them: its dependencies first
    (the route's, then its parameters'), then its own parameters (path,
    query, header, cookie, body), the errors collected in that order.

    app: the app.
    r: the route.
    req: the request.
    s: the solving.
    returns: the arguments (0 where a value failed).
    """
    for i in r.pre:
        run_dep(app, i, req, s)
    for p in r.params:
        if p.source == "dep":
            run_dep(app, p.dep, req, s)
    var args: list[int] = []
    var body_seen = false
    for p in r.params:
        var v = 0
        if (p.source == "form" or p.source == "file") and not s.form_read:
            var f = parse_form(req.header("content-type"), req.body)
            # FastAPI reads an empty form value as no value
            for k in f[0].keys():
                s.form_names.append(k)
                var vs = [x for x in f[0][k] if x != ""]
                if len(vs) > 0:
                    s.form[k] = vs
            s.files = f[1].clone()
            s.form_read = true
        if p.model:
            args.append(model_value(p, req, s, r.types))
            continue
        if p.source == "form":
            args.append(default_or(p, s.form.get(p.name).unwrap_or([]), r.types, s.errs))
            continue
        if p.source == "background":
            args.append(jbox(s.background.clone()))
            continue
        if p.source == "file":
            args.append(file_value(p, s.files.get(p.name).unwrap_or([]), s.errs))
            continue
        match p.source:
            case "dep":
                v = s.cache.get(p.dep).unwrap_or(0)
            case "path":
                v = text_value(p, [s.path_values.get(p.name).unwrap_or("")], r.types, s.errs)
            case "query":
                var raws = s.query.get(p.name).unwrap_or([])
                if len(raws) == 0 and p.has_default:
                    raws = p.defaults.clone()
                v = default_or(p, raws, r.types, s.errs)
            case "header":
                v = default_or(p, req.header_values(p.name), r.types, s.errs)
            case "cookie":
                var c = s.cookies.get(p.name)
                v = default_or(p, [c.unwrap()] if c.is_some() else [], r.types, s.errs)
            case "body":
                v = body_value(p, req, r.types, not body_seen, s.errs)
                body_seen = true
            case _:
                v = jbox(req.clone())
        if v != 0 and len(p.after) > 0 and given(p, req, s):
            v = validated(app, p, v, req, s)
        args.append(v)
    return args

def given(p: Param, req: Request, s: Solving) -> bool:
    """Whether the request gives a parameter (a default is not
    validated, as pydantic's is not).

    p: the parameter.
    req: the request.
    s: the solving.
    returns: whether it does.
    """
    match p.source:
        case "path":
            return true
        case "query":
            return len(s.query.get(p.name).unwrap_or([])) > 0
        case "header":
            return len(req.header_values(p.name)) > 0
        case "cookie":
            return s.cookies.get(p.name).is_some()
        case _:
            return false

def validated(app: App, p: Param, v: int, req: Request, s: var Solving) -> int:
    """A parameter's value through its validators (`param(after = ...)`):
    each takes the value (an Option's content) and returns the next.

    app: the app (its exception handlers).
    p: the parameter.
    v: its value's box (taken).
    req: the request.
    s: the solving (a failed validator's error, or its answer).
    returns: the value's box, or 0 when a validator failed.
    """
    var option = p.ty.kind == "option"
    if option and value_enum_name(v) != "Some":
        return v
    var raws: list[str] = []
    match p.source:
        case "path":
            raws = [s.path_values.get(p.name).unwrap_or("")]
        case "query":
            raws = s.query.get(p.name).unwrap_or([])
        case "header":
            raws = req.header_values(p.name)
        case _:
            raws = [s.cookies.get(p.name).unwrap_or("")]
    var input = JsonStr(raws[len(raws) - 1]) if len(raws) > 0 else JsonNull
    var cur = retain_box(enum_payload(v, 0)) if option else retain_box(v)
    release_box(v)
    for f in p.after:
        var out = call_typed_catching(f, [cur])
        release_box(cur)
        if out.ok:
            cur = out.value
            continue
        var loc = [JsonStr(where(p)), JsonStr(p.name)]
        if out.error_name == "ValueError":
            s.errs.append(
                FieldError(loc, "value_error", "Value error, " + out.error_message, input.clone(), JsonObject({"error": JsonObject({})})),
            )
            release_box(out.value)
        elif out.error_name == "AssertError":
            s.errs.append(
                FieldError(loc, "assertion_error", "Assertion failed, " + out.error_message, input.clone(), JsonObject({"error": JsonObject({})})),
            )
            release_box(out.value)
        else:
            s.early.append(error_response(app, out, req, "a validator"))
        return 0
    return option_some(cur) if option else cur

def is_union_type(t: TType, ts: TypeSet) -> bool:
    """Whether a type is a union enum (`@schema(union=...)`).

    t: the type.
    ts: the classes and enums.
    returns: it.
    """
    match ts.enums.get(t.name):
        case Some(e):
            return is_union(e)
        case None:
            return false

def union_form_value(p: Param, ut: TType, s: var Solving, ts: TypeSet) -> int:
    """A union from the form (FastAPI's: the whole form validated as the
    union; None for an optional one when no member's field is named).

    p: the parameter.
    ut: the union's type.
    s: the solving.
    ts: the classes and enums.
    returns: the value's box, or 0 with errors recorded.
    """
    var named = false
    for v in ts.enums[ut.name].variants:
        for pt in v[1]:
            match ts.classes.get(pt.name):
                case Some(c):
                    for f in c.fields:
                        if s.form_names.contains(f[0]):
                            named = true
                case None:
                    pass
    if not named and p.ty.kind == "option":
        return decode_json(JsonNull, p.ty, ts, [JsonStr("body")], s.errs)
    var members: dict[str, Json] = {}
    for k in s.form.keys():
        var vs = s.form[k]
        members[k] = JsonStr(vs[0]) if len(vs) == 1 else JsonArray([JsonStr(x) for x in vs])
    return decode_json(JsonObject(members), p.ty, ts, [JsonStr("body")], s.errs)

def file_value(p: Param, uploads: list[UploadFile], errs: var list[FieldError]) -> int:
    """A file parameter's value: an `UploadFile`, or a `str` of its bytes
    (FastAPI's `bytes`), a list of them, or an Option of one (None when
    no file is sent).

    p: the parameter.
    uploads: the files sent under its name.
    errs: the errors.
    returns: the value's box, or 0 with errors recorded.
    """
    var t = p.ty
    var inner = t.args[0] if t.kind == "option" else t
    var item = inner.args[0] if inner.kind == "list" else inner
    var upload = item.kind == "class"
    if len(uploads) == 0:
        if t.kind == "option":
            if upload:
                var no_file: Option[UploadFile] = None
                return jbox(no_file)
            var nothing: Option[str] = None
            return jbox(nothing)
        errs.append(
            FieldError([JsonStr("body"), JsonStr(p.name)], "missing", "Field required", JsonNull, JsonNull),
        )
        return 0
    if inner.kind == "list":
        if upload:
            return jbox(uploads.clone()) if t.kind != "option" else jbox(Some(uploads.clone()))
        var contents = [u.content for u in uploads]
        return jbox(contents) if t.kind != "option" else jbox(Some(contents))
    var u = uploads[len(uploads) - 1].clone()
    if upload:
        return jbox(u) if t.kind != "option" else jbox(Some(u))
    return jbox(u.content) if t.kind != "option" else jbox(Some(u.content))

def model_value(p: Param, req: Request, s: var Solving, ts: TypeSet) -> int:
    """A parameter model's value (FastAPI's: the class validated from its
    source's values, each field by its name; a list field takes every
    repetition, the others the last one; the source's other values are
    there for an `extra="forbid"` class to refuse).

    p: the parameter.
    req: the request.
    s: the solving (its parsed query and cookies; its errors).
    ts: the classes and enums.
    returns: the value's box, or 0 with errors recorded.
    """
    var mt = p.ty.args[0] if p.ty.kind == "option" else p.ty
    if mt.kind == "enum":
        return union_form_value(p, mt, s, ts)
    var c = ts.classes.get(mt.name).unwrap()
    var given: list[(str, list[str])] = []
    if p.source == "query":
        for k in s.query.keys():
            given.append((k, s.query[k].clone()))
    elif p.source == "form":
        for k in s.form.keys():
            given.append((k, s.form[k].clone()))
    elif p.source == "cookie":
        for k in s.cookies.keys():
            given.append((k, [s.cookies[k]]))
    else:
        for h in req.header_names():
            given.append((h, req.header_values(h)))
    var members: dict[str, Json] = {}
    var taken: list[str] = []
    for f in c.fields:
        var wire = f[0]
        if p.source == "header" and p.convert_underscores:
            wire = dashed(f[0])
        var ft = f[1].args[0] if f[1].kind == "option" else f[1]
        for g in given:
            if g[0] == wire or p.source == "header" and g[0] == wire.lower():
                taken.append(g[0])
                if ft.kind == "list" or ft.kind == "set":
                    members[f[0]] = JsonArray([JsonStr(x) for x in g[1]])
                elif len(g[1]) > 0:
                    members[f[0]] = JsonStr(g[1][len(g[1]) - 1])
    var named = len(taken) > 0
    if p.source == "form":
        # a field named with an empty value names the model all the same
        for f in c.fields:
            if s.form_names.contains(f[0]):
                named = true
    if not named and p.ty.kind == "option":
        # an optional model none of whose fields is given: None
        return decode_json(JsonNull, p.ty, ts, [JsonStr(where(p))], s.errs)
    for g in given:
        if not taken.contains(g[0]) and len(g[1]) > 0:
            members[g[0]] = JsonStr(g[1][0]) if len(g[1]) == 1 else JsonArray([JsonStr(x) for x in g[1]])
    var n0 = len(s.errs)
    var v = decode_json(JsonObject(members), p.ty, ts, [JsonStr(where(p))], s.errs)
    if p.source == "header" and p.convert_underscores:
        # an error names the header (FastAPI's alias: `-` for `_`)
        for i in range(n0, len(s.errs)):
            var loc = s.errs[i].loc.clone()
            if len(loc) > 1:
                match loc[1]:
                    case JsonStr(f):
                        loc[1] = JsonStr(dashed(f))
                    case _:
                        pass
            s.errs[i].loc = loc
    return v

def call_route(app: App, r: Route, req: Request, path_values: dict[str, str]) -> Response:
    """Validate a request against a route, call its handler, answer.

    app: the app (its dependencies).
    r: the route.
    req: the request.
    path_values: the path parameters' decoded values.
    returns: the response.
    """
    var s = Solving(
        parse_query(req.query),
        parse_cookies(req.header("cookie")),
        path_values.clone(),
        {},
        [],
        [],
    )
    var args = solve(app, r, req, s)
    var res = Response()
    if len(s.early) > 0:
        res = s.early[0].clone()
    elif len(s.errs) > 0:
        var rve = RequestValidationError(error_items(s.errs), request_body_json(req))
        var h = app.handler_for("RequestValidationError")
        res = call_exception_handler(h, req, jbox(rve)) if h != 0 else request_validation_exception_handler(req, rve)
    else:
        var out = call_typed_catching(r.handler, args)
        if out.ok:
            res = result_response(r, out.value)
        else:
            res = error_response(app, out, req, "the handler")
        if len(s.gens) > 0:
            # the dependencies with `yield`, last first: the handler's error
            # raised at their yield, else the rest of their code
            var err = 0
            if not out.ok and out.error_name != "panic":
                err = retain(out.value)
            var changed = false
            var k = len(s.gens)
            while k > 0:
                k -= 1
                var step = gen_call(s.gens[k], "throw", err) if err != 0 else gen_call(s.gens[k], "next")
                if step[0] == "error":
                    if err != 0:
                        release_box(err)
                    err = step[1]
                    changed = true
                elif step[0] == "item":
                    release_box(step[1])
            if err != 0 and (changed or not out.ok):
                res = error_response(app, error_result(err), req, "a dependency")
            elif err != 0:
                release_box(err)
        release_box(out.value)
    if len(s.early) > 0 or len(s.errs) > 0:
        # a request that failed before its handler: the dependencies end
        for g in s.gens:
            var step = gen_call(g, "close")
            release_box(step[1])
    for g in s.gens:
        release_box(g)
    release_args(r, args)
    for k in s.cache.keys():
        release_box(s.cache[k])
    res.background = Some(s.background.clone())
    return res

def is_json_type(content_type: str) -> bool:
    """Whether a content type is JSON's (`application/json`,
    `application/*+json`), as FastAPI reads a body.

    content_type: the Content-Type header.
    returns: it.
    """
    var t = content_type
    var semi = t.find(";")
    if semi >= 0:
        t = t.byte_slice(0, semi)
    t = t.trim().lower()
    if t == "application/json":
        return true
    return t.starts_with("application/") and t.ends_with("+json")

def body_value(
    p: Param,
    req: Request,
    ts: TypeSet,
    report: bool,
    errs: var list[FieldError],
) -> int:
    """The body parameter's value: FastAPI's reading. No body is a
    missing one; a JSON content type's body is parsed (Python's error
    when it is not JSON); any other body is its text, validated as a
    string. An embedded parameter is the body's member of its name.

    p: the parameter.
    req: the request.
    ts: the classes and enums.
    report: whether a body that is not JSON is reported (the first
        body parameter's).
    errs: the errors.
    returns: the value's box, or 0 with errors recorded.
    """
    var loc = [JsonStr("body")]
    if p.embed:
        loc.append(JsonStr(p.name))
    if req.body == "":
        if p.ty.kind == "option":
            return decode_json(JsonNull, p.ty, ts, loc, errs)
        errs.append(FieldError(loc.clone(), "missing", "Field required", JsonNull, JsonNull))
        return 0
    if not is_json_type(req.header("content-type")):
        return decode_json(JsonStr(req.body), p.ty, ts, loc, errs)
    var parsed: list[Json] = []
    try:
        parsed.append(json_loads(req.body))
        if p.embed:
            var member = JsonNull
            var found = false
            match parsed[0]:
                case JsonObject(_):
                    match parsed[0].get(p.name):
                        case Some(m):
                            member = m.clone()
                            found = true
                        case None:
                            pass
                case _:
                    pass
            if not found:
                if p.ty.kind == "option":
                    return decode_json(JsonNull, p.ty, ts, loc, errs)
                errs.append(
                    FieldError(loc.clone(), "missing", "Field required", JsonNull, JsonNull),
                )
                return 0
            return constrained(decode_json(member, p.ty, ts, loc, errs), p, member, loc, errs)
        return constrained(decode_json(parsed[0], p.ty, ts, loc, errs), p, parsed[0], loc, errs)
    except ValueError as err:
        if not report:
            return 0
        var e = json_error_at(err.message())
        errs.append(
            FieldError([JsonStr("body"), JsonInt(e[0])], "json_invalid", "JSON decode error", JsonObject({}), JsonObject({"error": JsonStr(e[1])})),
        )
        return 0
    return decode_json(parsed[0], p.ty, ts, loc, errs)

def json_error_at(message: str) -> (int, str):
    """Where `json_loads` stopped and why, from its error (Python's
    `JSONDecodeError`: `msg: line L column C (char N)`), as FastAPI
    reports a body that is not JSON: N and msg.

    message: the error's message.
    returns: the code point index and the message without its place.
    """
    var place = message.find(": line ")
    var char_at = message.find(" (char ")
    if place < 0 or char_at < 0 or not message.ends_with(")"):
        return (0, message)
    var n = message.byte_slice(char_at + 7, message.byte_len() - 1).parse_int().unwrap_or(0)
    return (n, message.byte_slice(0, place))

def result_response(r: Route, v: int) -> Response:
    """A handler's result as the response: a `Response` as it is, none as
    an empty body, a `str` as it is under a `response_class`, anything
    else as JSON with the route's status (through its `response_model`
    when it has one: validated as that type, the fields it lacks
    dropped; a result that is not one is a 500).

    r: the route.
    v: the result's box.
    returns: the response.
    """
    if r.result_type.kind == "class" and r.result_type.name == "Response":
        var res: Response = cast(v)
        return res.clone()
    if r.result_type.kind == "none" or r.status == 204:
        return Response(r.status, "", "", {})
    if r.result_type.kind == "iterator":
        return stream_response(r, v)
    var j = encode_box(v, r.result_type, r.types)
    if r.media != "":
        var ct = r.media + "; charset=utf-8" if r.media.starts_with("text/") else r.media
        match j:
            case JsonStr(text):
                return Response(r.status, text, ct, {})
            case _:
                return Response(
                    r.status,
                    json_dumps(j, ensure_ascii = false, separators = (",", ":")),
                    ct,
                    {},
                )
    var given = j.clone()
    if r.out.spell() != r.result_type.spell():
        var errs: list[FieldError] = []
        var w = decode_json(j, r.out, r.out_types, [JsonStr("response")], errs)
        if len(errs) > 0:
            eprint(
                f"patapi: {r.method} {r.template}: the result is not a {r.out.spell()}: {errs[0].msg}",
            )
            return text_response("Internal Server Error", 500)
        j = encode_box(w, r.out, r.out_types)
        release_box(w)
    j = shaped(j, given, r.out, r.out_types, r.shaping, true)
    return json_response(j, r.status)

def stream_response(r: Route, g: int) -> Response:
    """A generator's items as the response: JSON Lines, or server-sent
    events under `response_class = "text/event-stream"` (FastAPI's
    `EventSourceResponse`: `data: <item>` blocks).

    r: the route.
    g: the generator's box (borrowed).
    returns: the response.
    """
    var item_t = r.result_type.args[0]
    var sse = r.media == "text/event-stream"
    var body = ""
    while true:
        var step = gen_call(g, "next")
        if step[0] != "item":
            if step[0] == "error":
                var e = error_result(step[1])
                eprint(
                    f"patapi: {r.method} {r.template}: the stream raised {e.error_name}: {e.error_message}",
                )
                release_box(e.value)
            break
        if sse and item_t.kind == "class" and short_name(item_t.name) == "ServerSentEvent":
            var ev: ServerSentEvent = cast(step[1])
            body += format_sse_event(ev)
            release_box(step[1])
            continue
        # an untyped item (Json) as Python's json.dumps writes it, a typed
        # one as pydantic does
        var ej = encode_box(step[1], item_t, r.types)
        var line = json_dumps(ej) if is_any(item_t, r.types) else json_dumps(ej, ensure_ascii = false, separators = (",", ":"))
        release_box(step[1])
        if sse:
            body += "data: " + line + "\n\n"
        else:
            body += line + "\n"
    if sse:
        return Response(
            r.status,
            body,
            "text/event-stream; charset=utf-8",
            {"x-accel-buffering": "no"},
        )
    return Response(r.status, body, "application/jsonl", {})

def shaped(j: Json, given: Json, t: TType, ts: TypeSet, o: OutSpec, top: bool) -> Json:
    """A response's JSON with a route's `response_model_*` options

    j: the response's JSON (by the response's type).
    given: the result's own JSON (what it set).
    t: the response's type.
    ts: its classes and enums.
    o: the options.
    top: whether j is the response itself (include and exclude apply).
    applied: the fields the result did not set dropped (a `Json`
    result's absent keys; a typed result sets every field), those equal
    to their defaults, those that are null; at the top level, only the
    included fields kept and the excluded ones dropped. [not a parameter]
    returns: the JSON.
    """
    var inner = t.args[0] if t.kind == "option" else t
    match j:
        case JsonArray(xs):
            if inner.kind == "list" or inner.kind == "set":
                var gs: list[Json] = []
                match given:
                    case JsonArray(ys):
                        gs = ys.clone()
                    case _:
                        pass
                var out: list[Json] = []
                for i in range(len(xs)):
                    out.append(
                        shaped(xs[i], gs[i] if i < len(gs) else xs[i], inner.args[0], ts, o, false),
                    )
                return JsonArray(out)
            return j.clone()
        case JsonObject(members):
            if inner.kind != "class":
                return j.clone()
            var c = ts.classes.get(inner.name)
            var out: dict[str, Json] = {}
            for name in members:
                if top and len(o.response_model_include) > 0 and not o.response_model_include.contains(name):
                    continue
                if top and o.response_model_exclude.contains(name):
                    continue
                var g = given.get(name)
                if o.response_model_exclude_unset and g.is_none():
                    continue
                match members[name]:
                    case JsonNull:
                        if o.response_model_exclude_none:
                            continue
                    case _:
                        pass
                if o.response_model_exclude_defaults and c.is_some():
                    var same = false
                    match c.unwrap().defaults.get(name):
                        case Some(d):
                            try:
                                same = json_dumps(json_loads(d), ensure_ascii = false, separators = (",", ":")) == json_dumps(members[name], ensure_ascii = false, separators = (",", ":"))
                            except ValueError:
                                pass
                        case None:
                            pass
                    if same:
                        continue
                var ft = inner
                for f in c.unwrap().fields if c.is_some() else []:
                    if f[0] == name:
                        ft = f[1]
                out[name] = shaped(members[name], g.unwrap_or(members[name]), ft, ts, o, false)
            return JsonObject(out)
        case _:
            return j.clone()

def origin_allowed(c: Cors, origin: str) -> bool:
    """Whether a policy allows an origin.

    c: the policy.
    origin: the Origin header.
    returns: it.
    """
    return c.origins.contains("*") or c.origins.contains(origin)

def cors_methods(c: Cors) -> list[str]:
    """A policy's methods (Starlette's: "*" is every method).

    c: the policy.
    returns: them.
    """
    if c.methods.contains("*"):
        return ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT", "QUERY"]
    return c.methods.clone()

def with_vary_origin(res: var Response):
    """Add `Origin` to a response's Vary header.

    res: the response.
    """
    match res.headers.get("vary"):
        case Some(v):
            res.headers["vary"] = v + ", Origin"
        case None:
            res.headers["vary"] = "Origin"

def cors_headers(c: Cors, req: Request, res: own Response) -> Response:
    """A response with the CORS headers a request's origin gets
    (Starlette's CORSMiddleware).

    c: the policy.
    req: the request.
    res: the response.
    returns: it, with the headers.
    """
    var out = move res
    var origin = req.header("origin")
    var all_origins = c.origins.contains("*")
    if origin != "":
        if all_origins:
            out.headers["access-control-allow-origin"] = "*"
        if c.credentials:
            out.headers["access-control-allow-credentials"] = "true"
        if len(c.expose_headers) > 0:
            out.headers["access-control-expose-headers"] = ", ".join(c.expose_headers)
    if origin != "" and all_origins and c.credentials or origin != "" and not all_origins and origin_allowed(c, origin):
        out.headers["access-control-allow-origin"] = origin
    with_vary_origin(out)
    return out

def preflight(c: Cors, req: Request) -> Response:
    """A CORS preflight's answer, Starlette's: 200 "OK" with the allowed
    methods and headers, or 400 naming what is not allowed.

    c: the policy.
    req: the request.
    returns: the response.
    """
    var origin = req.header("origin")
    var m = req.header("access-control-request-method")
    var methods = cors_methods(c)
    var all_origins = c.origins.contains("*")
    var all_headers = c.headers.contains("*")
    var explicit = not all_origins or c.credentials
    var hs: dict[str, str] = {}
    hs["vary"] = "Origin, Access-Control-Request-Method, Access-Control-Request-Headers, Access-Control-Request-Private-Network"
    if not explicit:
        hs["access-control-allow-origin"] = "*"
    hs["access-control-allow-methods"] = ", ".join(methods)
    hs["access-control-max-age"] = str(c.max_age)
    var allowed: list[str] = ["Accept", "Accept-Language", "Content-Language", "Content-Type"]
    for h in c.headers:
        if not allowed.contains(h):
            allowed.append(h)
    allowed = sorted(allowed)
    if not all_headers:
        hs["access-control-allow-headers"] = ", ".join(allowed)
    if c.credentials:
        hs["access-control-allow-credentials"] = "true"
    var failures: list[str] = []
    if origin_allowed(c, origin):
        if explicit:
            hs["access-control-allow-origin"] = origin
    else:
        failures.append("origin")
    if not methods.contains(m):
        failures.append("method")
    var asked = req.header("access-control-request-headers")
    var has_asked = req.header_values("access-control-request-headers").len() > 0
    if all_headers and has_asked:
        hs["access-control-allow-headers"] = asked
    elif has_asked:
        var lower = [h.lower() for h in allowed]
        for h in asked.split(","):
            if not lower.contains(h.lower().trim()):
                failures.append("headers")
                break
    if req.header_values("access-control-request-private-network").len() > 0:
        failures.append("private-network")
    var res = text_response("Disallowed CORS " + ", ".join(failures), 400) if len(failures) > 0 else text_response("OK", 200)
    for k in hs.keys():
        res.headers[k] = hs[k]
    return res

async def serve(app: Arc[App], l: Listener) throws IoError:
    """The accept loop: each connection a future started beside it on this
    event loop (spawn_local), so that every connection, idle ones too,
    shares one thread, and the handlers run one at a time: an app's
    globals are never written by two of them at once. (A task per
    connection held a pool thread while the connection waited: as many
    open connections as cores stopped the server, and two handlers could
    write one global together.)

    app: the application.
    l: the listener.
    throws IoError: accepting failed.
    """
    while true:
        var c = await l.accept()
        spawn_local(serve_conn_quietly(app.clone(), c)).detach()

async def serve_conn_quietly(app: Arc[App], c: Conn):
    """Serve one connection; a socket's failure (the client reset it) ends
    it without a report.

    app: the application.
    c: the connection.
    """
    try:
        await serve_conn(app, c)
    except IoError:
        pass

async def serve_conn(app: Arc[App], c: Conn) throws IoError:
    """Serve one connection while it is kept alive.

    app: the application.
    c: the connection.
    throws IoError: a socket failed.
    """
    var r = Reader()
    while true:
        var req: Option[Request] = None
        try:
            req = await read_request(c, r, app.limits)
        except HttpError as e:
            await write_response(c, detail_response(e.status, e.detail), false, false)
            c.close()
            return
        if req.is_none():
            c.close()
            return
        var q = req.unwrap()
        var keep = q.keep_alive()
        var res = app.dispatch(q)
        await write_response(c, res, keep, q.method == "HEAD")
        match res.background:
            case Some(b):
                b.run()
            case None:
                pass
        if not keep:
            c.close()
            return
