# names: openapi_doc docs_page schema_of
"""OpenAPI 3.1 for patapi: every route's parameters, request body and
response, from the handlers' types; the classes and enums they reach as
`components/schemas`; FastAPI's validation error schema; and the Swagger
UI page that reads it."""

from routing import Route, Param
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject, json_loads
from patdyn.types import TType, TypeSet, ClassType, EnumType
from patdyn.typed import is_json_enum, is_union, tag_of
from patdyn.rich import rich_kind, date_kind

def schema_ref(name: str) -> Json:
    """A `$ref` to a component schema.

    name: the component.
    returns: the reference.
    """
    return JsonObject({"$ref": JsonStr("#/components/schemas/" + component_name(name))})

def component_name(name: str) -> str:
    """A class's or an enum's name as a component key: its name without
    its module (FastAPI's: the class name), a generic's brackets and
    commas as underscores.

    name: the name.
    returns: the key.
    """
    var base = name
    var bracket = base.find("[")
    var head = base if bracket < 0 else base.byte_slice(0, bracket)
    var dot = head.find(".")
    while dot >= 0:
        head = head.byte_slice(dot + 1, head.byte_len())
        dot = head.find(".")
    if bracket >= 0:
        head = head + base.byte_slice(bracket, base.byte_len())
    var out = ""
    for c in head:
        if c == '[' or c == ',' or c == ' ':
            if not out.ends_with("_"):
                out += "_"
        elif c != ']':
            out += str(c)
    return out

def py_title(s: str) -> str:
    """Python's `str.title()` of a name with its underscores as spaces
    (pydantic's titles: `item_id` is "Item Id", `user-agent` "User-Agent").

    s: the name.
    returns: the title.
    """
    var out = ""
    var prev_letter = false
    for c in s.replace("_", " "):
        var k = int(c)
        var is_upper = k >= 65 and k <= 90
        var is_lower = k >= 97 and k <= 122
        if is_upper or is_lower:
            if prev_letter:
                out += str(char(k + 32)) if is_upper else str(c)
            else:
                out += str(char(k - 32)) if is_lower else str(c)
            prev_letter = true
        else:
            out += str(c)
            prev_letter = false
    return out

def with_title(schema: Json, title: str) -> Json:
    """A schema with a title (a `$ref` stays as it is, as pydantic
    writes it).

    schema: the schema.
    title: the title.
    returns: the schema.
    """
    match schema:
        case JsonObject(members):
            if members.contains("$ref") or members.contains("title"):
                return schema.clone()
            var out = members.clone()
            out["title"] = JsonStr(title)
            return JsonObject(out)
        case _:
            return schema.clone()

def is_annotation(key: str) -> bool:
    """Whether a bracket key is a JSON Schema annotation (it describes
    the value; the others check it).

    key: the key.
    returns: it.
    """
    return key == "title" or key == "description" or key == "examples" or key == "deprecated"

def with_constraints(schema: Json, cons: Json) -> Json:
    """A schema with its brackets' keywords: the checks on the value
    (an Option's: its `anyOf`'s first schema), the annotations on the
    schema itself, as pydantic writes them.

    schema: the schema.
    cons: the brackets (a JSON object; anything else: none).
    returns: the schema.
    """
    var s = with_checks(schema, cons)
    match cons:
        case JsonObject(given):
            match s:
                case JsonObject(members):
                    var out: dict[str, Json] = {}
                    for k in members:
                        if not (is_annotation(k) and given.contains(k)):
                            out[k] = members[k].clone()
                    for k in given:
                        if is_annotation(k):
                            out[k] = given[k].clone()
                    return JsonObject(out)
                case _:
                    return s
        case _:
            return s

def with_checks(schema: Json, cons: Json) -> Json:
    """A schema with its constraints' keywords (pydantic's: ge `minimum`,
    gt `exclusiveMinimum`, le `maximum`, lt `exclusiveMaximum`,
    multiple_of `multipleOf`, min_length/max_length `minLength`/
    `maxLength` for a string, `minItems`/`maxItems` for an array, pattern
    `pattern`), on an Option's value (its `anyOf`'s first schema).

    schema: the schema.
    cons: the constraints (a JSON object; anything else: none).
    returns: the schema.
    """
    var given: dict[str, Json] = {}
    match cons:
        case JsonObject(d):
            given = d.clone()
        case _:
            return schema.clone()
    match schema:
        case JsonObject(members):
            var out: dict[str, Json] = {}
            var array = false
            match members.get("type"):
                case Some(JsonStr(t)):
                    array = t == "array"
                case _:
                    pass
            for k in members:
                if k == "anyOf":
                    match members[k]:
                        case JsonArray(xs):
                            var first: list[Json] = []
                            for i in range(len(xs)):
                                first.append(with_checks(xs[i], cons) if i == 0 else xs[i].clone())
                            out["anyOf"] = JsonArray(first)
                            continue
                        case _:
                            pass
                out[k] = members[k].clone()
            if members.contains("anyOf"):
                return JsonObject(out)
            for c in given:
                var key = c
                if is_annotation(key):
                    continue
                # a table's column settings (a database library's)
                if key == "primary_key" or key == "index" or key == "unique" or key == "foreign_key":
                    continue
                if key == "ge":
                    key = "minimum"
                elif key == "gt":
                    key = "exclusiveMinimum"
                elif key == "le":
                    key = "maximum"
                elif key == "lt":
                    key = "exclusiveMaximum"
                elif key == "multiple_of":
                    key = "multipleOf"
                elif key == "min_length":
                    key = "minItems" if array else "minLength"
                elif key == "max_length":
                    key = "maxItems" if array else "maxLength"
                elif key == "literal":
                    # one value is pydantic's `const`
                    match given[c]:
                        case JsonArray(xs):
                            if len(xs) == 1:
                                out["const"] = xs[0].clone()
                                continue
                        case _:
                            pass
                    key = "enum"
                out[key] = given[c].clone()
            return JsonObject(out)
        case _:
            return schema.clone()

def with_member(schema: Json, key: str, v: Json) -> Json:
    """A schema with one more member.

    schema: the schema.
    key: the member's name.
    v: its value.
    returns: the schema.
    """
    match schema:
        case JsonObject(members):
            var out = members.clone()
            out[key] = v.clone()
            return JsonObject(out)
        case _:
            return schema.clone()

def short(name: str) -> str:
    """A class's name without its module.

    name: the name.
    returns: it.
    """
    var parts = name.split(".")
    return parts[len(parts) - 1]

def with_default(schema: Json, d: Json) -> Json:
    """A schema with a default.

    schema: the schema.
    d: the default.
    returns: the schema.
    """
    match schema:
        case JsonObject(members):
            var out = members.clone()
            out["default"] = d.clone()
            return JsonObject(out)
        case _:
            return schema.clone()

def schema_of(t: TType, ts: TypeSet, comps: var dict[str, Json]) -> Json:
    """A type's JSON Schema; the classes and enums it reaches are added to
    the components.

    t: the type.
    ts: the classes and enums.
    comps: the components so far.
    returns: the schema.
    """
    match t.kind:
        case "int":
            return JsonObject({"type": JsonStr("integer")})
        case "float":
            return JsonObject({"type": JsonStr("number")})
        case "bool":
            return JsonObject({"type": JsonStr("boolean")})
        case "str":
            return JsonObject({"type": JsonStr("string")})
        case "char":
            return JsonObject(
                {"type": JsonStr("string"), "minLength": JsonInt(1), "maxLength": JsonInt(1)},
            )
        case "none":
            return JsonObject({"type": JsonStr("null")})
        case "option":
            return JsonObject(
                {"anyOf": JsonArray([schema_of(t.args[0], ts, comps), JsonObject({"type": JsonStr("null")})])},
            )
        case "list":
            return JsonObject({"type": JsonStr("array"), "items": schema_of(t.args[0], ts, comps)})
        case "set":
            return JsonObject(
                {"type": JsonStr("array"), "items": schema_of(t.args[0], ts, comps), "uniqueItems": JsonBool(true)},
            )
        case "tuple":
            var items: list[Json] = []
            for a in t.args:
                items.append(schema_of(a, ts, comps))
            var n = len(t.args)
            return JsonObject(
                {"type": JsonStr("array"), "prefixItems": JsonArray(items), "minItems": JsonInt(n), "maxItems": JsonInt(n)},
            )
        case "dict":
            return JsonObject(
                {"type": JsonStr("object"), "additionalProperties": schema_of(t.args[1], ts, comps)},
            )
        case "class":
            match date_kind(t.name):
                case "datetime":
                    return JsonObject({"type": JsonStr("string"), "format": JsonStr("date-time")})
                case "date":
                    return JsonObject({"type": JsonStr("string"), "format": JsonStr("date")})
                case "time":
                    return JsonObject({"type": JsonStr("string"), "format": JsonStr("time")})
                case "timedelta":
                    return JsonObject({"type": JsonStr("string"), "format": JsonStr("duration")})
                case _:
                    pass
            match rich_kind(t.name):
                case "url":
                    return JsonObject(
                        {"type": JsonStr("string"), "maxLength": JsonInt(2083), "minLength": JsonInt(1), "format": JsonStr("uri")},
                    )
                case "email":
                    return JsonObject({"type": JsonStr("string"), "format": JsonStr("email")})
                case "uuid":
                    return JsonObject({"type": JsonStr("string"), "format": JsonStr("uuid")})
                case _:
                    pass
            add_class(t.name, ts, comps)
            return schema_ref(t.name)
        case "enum":
            # std.json's Json: any JSON value (a Python handler's dict)
            match ts.enums.get(t.name):
                case Some(e):
                    if is_json_enum(e):
                        return JsonObject({})
                case None:
                    pass
            match ts.enums.get(t.name):
                case Some(e):
                    if is_union(e):
                        return union_schema(e, ts, comps)
                case None:
                    pass
            add_enum(t.name, ts, comps)
            return schema_ref(t.name)
        case _:
            return JsonObject({})

def union_schema(e: EnumType, ts: TypeSet, comps: var dict[str, Json]) -> Json:
    """A union's schema, pydantic's: its members `anyOf`, or `oneOf` with
    the discriminator's mapping of each tag to its member.

    e: the union.
    ts: the classes and enums.
    comps: the components.
    returns: the schema.
    """
    var members: list[Json] = []
    var mapping: dict[str, Json] = {}
    var disc = ""
    try:
        match json_loads(e.meta).get("discriminator"):
            case Some(JsonStr(d)):
                disc = d
            case _:
                pass
    except ValueError:
        pass
    for v in e.variants:
        if len(v[1]) != 1:
            continue
        var s = schema_of(v[1][0], ts, comps)
        if disc != "" and v[1][0].kind == "class":
            match ts.classes.get(v[1][0].name):
                case Some(c):
                    mapping[tag_of(c, disc)] = s.clone()
                case None:
                    pass
        members.append(s)
    if disc == "":
        return JsonObject({"anyOf": JsonArray(members)})
    var refs: dict[str, Json] = {}
    for k in mapping:
        match mapping[k].get("$ref"):
            case Some(r):
                refs[k] = r.clone()
            case None:
                pass
    return JsonObject(
        {"oneOf": JsonArray(members), "discriminator": JsonObject({"propertyName": JsonStr(disc), "mapping": JsonObject(refs)})},
    )

def float_bounds(s: Json) -> Json:
    """A component's schema with its bounds as floats, as FastAPI writes
    a component (its OpenAPI model types `minimum`, `maximum`, their
    exclusive forms and `multipleOf` as floats).

    s: the schema.
    returns: it.
    """
    match s:
        case JsonObject(members):
            var out: dict[str, Json] = {}
            for k in members:
                var bound = k == "minimum" or k == "maximum" or k == "exclusiveMinimum" or k == "exclusiveMaximum" or k == "multipleOf"
                match members[k]:
                    case JsonInt(i):
                        out[k] = JsonFloat(float(i)) if bound else JsonInt(i)
                    case _:
                        out[k] = float_bounds(members[k])
            return JsonObject(out)
        case JsonArray(xs):
            return JsonArray([float_bounds(x) for x in xs])
        case _:
            return s.clone()

def set_comp(comps: var dict[str, Json], key: str, body: own Json):
    """Replace a component's placeholder by its schema.

    comps: the components.
    key: the component.
    body: its schema.
    """
    if comps.contains(key):
        comps[key] = float_bounds(body)

def add_class(name: str, ts: TypeSet, comps: var dict[str, Json]):
    """Add a class's schema (and those its fields reach), as pydantic
    writes a model's: titled properties, the required ones listed.

    name: the class.
    ts: the classes and enums.
    comps: the components.
    """
    var key = component_name(name)
    if comps.contains(key):
        return
    match ts.classes.get(name):
        case Some(c):
            # a placeholder first: a class that reaches itself refers to it
            comps[key] = JsonNull
            var props: dict[str, Json] = {}
            var req: list[Json] = []
            for f in c.fields:
                var s = schema_of(f[1], ts, comps)
                match c.constraints.get(f[0]):
                    case Some(ct):
                        try:
                            s = with_constraints(s, json_loads(ct))
                        except ValueError:
                            pass
                    case None:
                        pass
                match c.defaults.get(f[0]):
                    case Some(d):
                        try:
                            var dj = json_loads(d)
                            match dj:
                                case JsonNull:
                                    pass
                                case _:
                                    s = with_default(s, dj)
                        except ValueError:
                            pass
                    case None:
                        req.append(JsonStr(f[0]))
                # pydantic titles a field but one of a model or an enum
                # (through an Option): those have their own
                var ft = f[1].args[0] if f[1].kind == "option" else f[1]
                var own_title = ft.kind == "class" and rich_kind(ft.name) == "" and date_kind(ft.name) == "" or ft.kind == "enum" and not is_any_type(ft, ts)
                props[f[0]] = s if own_title else with_title(s, py_title(f[0]))
            var body: dict[str, Json] = {"properties": JsonObject(props), "type": JsonStr("object")}
            if len(req) > 0:
                body["required"] = JsonArray(req)
            var title = key
            if c.meta != "":
                # the class's @schema(...): pydantic's model_config and
                # json_schema_extra
                try:
                    var meta = json_loads(c.meta)
                    match meta.get("extra"):
                        case Some(JsonStr("forbid")):
                            body["additionalProperties"] = JsonBool(false)
                        case _:
                            pass
                    match meta.get("title"):
                        case Some(JsonStr(t)):
                            title = t
                        case _:
                            pass
                    for k in ["description", "examples", "deprecated"]:
                        match meta.get(k):
                            case Some(v):
                                body[k] = v.clone()
                            case None:
                                pass
                except ValueError:
                    pass
            body["title"] = JsonStr(title)
            set_comp(comps, key, JsonObject(body))
        case None:
            return

def add_enum(name: str, ts: TypeSet, comps: var dict[str, Json]):
    """Add an enum's schema: a string enum when its variants carry
    nothing, else one of the names or `{"Variant": payload}` objects.

    name: the enum.
    ts: the classes and enums.
    comps: the components.
    """
    var key = component_name(name)
    if comps.contains(key):
        return
    match ts.enums.get(name):
        case Some(e):
            comps[key] = JsonNull
            var units: list[Json] = []
            var shapes: list[Json] = []
            for v in e.variants:
                if len(v[1]) == 0:
                    units.append(JsonStr(v[0]))
                elif len(v[1]) == 1:
                    var s = schema_of(v[1][0], ts, comps)
                    shapes.append(
                        JsonObject({"type": JsonStr("object"), "properties": JsonObject({v[0]: s}), "required": JsonArray([JsonStr(v[0])]), "additionalProperties": JsonBool(false)}),
                    )
                else:
                    var items: list[Json] = []
                    for p in v[1]:
                        items.append(schema_of(p, ts, comps))
                    var n = len(v[1])
                    var arr = JsonObject(
                        {"type": JsonStr("array"), "prefixItems": JsonArray(items), "minItems": JsonInt(n), "maxItems": JsonInt(n)},
                    )
                    shapes.append(
                        JsonObject({"type": JsonStr("object"), "properties": JsonObject({v[0]: arr}), "required": JsonArray([JsonStr(v[0])]), "additionalProperties": JsonBool(false)}),
                    )
            var body = JsonObject({})
            if len(shapes) == 0:
                body = JsonObject(
                    {"type": JsonStr("string"), "enum": JsonArray(units), "title": JsonStr(key)},
                )
            elif len(units) == 0:
                body = JsonObject({"oneOf": JsonArray(shapes), "title": JsonStr(key)})
            else:
                shapes.append(JsonObject({"type": JsonStr("string"), "enum": JsonArray(units)}))
                body = JsonObject({"oneOf": JsonArray(shapes), "title": JsonStr(key)})
            set_comp(comps, key, body)
        case None:
            return

def validation_schemas() -> dict[str, Json]:
    """FastAPI's HTTPValidationError and ValidationError schemas.

    returns: the two components.
    """
    var loc_item = JsonObject(
        {"anyOf": JsonArray([JsonObject({"type": JsonStr("string")}), JsonObject({"type": JsonStr("integer")})])},
    )
    var ve_props = JsonObject(
        {"loc": JsonObject({"items": loc_item, "type": JsonStr("array"), "title": JsonStr("Location")}), "msg": JsonObject({"type": JsonStr("string"), "title": JsonStr("Message")}), "type": JsonObject({"type": JsonStr("string"), "title": JsonStr("Error Type")}), "input": JsonObject({"title": JsonStr("Input")}), "ctx": JsonObject({"type": JsonStr("object"), "title": JsonStr("Context")})},
    )
    var ve = JsonObject(
        {"properties": ve_props, "type": JsonStr("object"), "required": JsonArray([JsonStr("loc"), JsonStr("msg"), JsonStr("type")]), "title": JsonStr("ValidationError")},
    )
    var hve = JsonObject(
        {"properties": JsonObject({"detail": JsonObject({"items": JsonObject({"$ref": JsonStr("#/components/schemas/ValidationError")}), "type": JsonStr("array"), "title": JsonStr("Detail")})}), "type": JsonStr("object"), "title": JsonStr("HTTPValidationError")},
    )
    return {"HTTPValidationError": hve, "ValidationError": ve}

def param_schema(p: Param, ts: TypeSet, comps: var dict[str, Json]) -> Json:
    """A parameter's schema as FastAPI writes it: the type's, its default
    when it has one, its title.

    p: the parameter.
    ts: the classes and enums.
    comps: the components.
    returns: the schema.
    """
    var s = JsonObject({})
    if not is_any_type(p.ty, ts):
        s = with_constraints(schema_of(p.ty, ts, comps), p.cons)
    if p.has_value_default:
        match p.value_default:
            case JsonNull:
                pass
            case _:
                s = with_default(s, p.value_default)
        return with_title(s, py_title(p.name))
    if p.has_default and (p.ty.kind == "list" or p.ty.kind == "option" and p.ty.args[0].kind == "list"):
        var ds: list[Json] = []
        for x in p.defaults:
            ds.append(JsonStr(x))
        return with_title(with_default(s, JsonArray(ds)), py_title(p.name))
    if p.has_default:
        var t = p.ty.args[0] if p.ty.kind == "option" else p.ty
        var d = JsonStr(p.default)
        match t.kind:
            case "int":
                match p.default.parse_int():
                    case Some(i):
                        d = JsonInt(i)
                    case None:
                        pass
            case "float":
                match p.default.parse_float():
                    case Some(f):
                        d = JsonFloat(f)
                    case None:
                        pass
            case "bool":
                var l = p.default.lower()
                d = JsonBool(l == "true" or l == "1" or l == "yes" or l == "on")
            case _:
                pass
        s = with_default(s, d)
    return with_title(s, py_title(p.name))

def is_any_type(t: TType, ts: TypeSet) -> bool:
    """Whether a type is std.json's Json (any value).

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

def flat_params(
    r: Route,
    providers: list[Route],
    seen: var list[int],
    out: var list[(Param, TypeSet)],
):
    """A route's request parameters and its dependencies' (each dependency
    once), with their routes' types.

    r: the route.
    providers: the app's dependencies.
    seen: the dependencies already listed.
    out: the parameters, appended to.
    """
    for p in r.params:
        if p.source != "dep" and p.source != "request" and p.source != "background":
            out.append((p.clone(), r.types.clone()))
    var deps = r.pre.clone()
    for p in r.params:
        if p.source == "dep":
            deps.append(p.dep)
    for i in deps:
        if not seen.contains(i):
            seen.append(i)
            flat_params(providers[i], providers, seen, out)

def operation(r: Route, comps: var dict[str, Json], providers: list[Route]) -> Json:
    """One route's operation object: its parameters and its dependencies',
    grouped as FastAPI groups them (path, query, header, cookie; each
    name once).

    r: the route.
    comps: the components.
    providers: the app's dependencies.
    returns: the operation.
    """
    var members: dict[str, Json] = {}
    if len(r.op.tags) > 0:
        var tags: list[Json] = []
        for t in r.op.tags:
            tags.append(JsonStr(t))
        members["tags"] = JsonArray(tags)
    var summary = r.op.summary
    if summary == "":
        summary = py_title(r.name)
    members["summary"] = JsonStr(summary)
    if r.op.description != "":
        members["description"] = JsonStr(r.op.description)
    members["operationId"] = JsonStr(operation_id(r))
    if r.op.deprecated:
        members["deprecated"] = JsonBool(true)
    var params: list[Json] = []
    var bodies: list[Json] = []
    var validated = false
    var seen: list[int] = []
    var flat: list[(Param, TypeSet)] = []
    flat_params(r, providers, seen, flat)
    var listed: list[str] = []
    for src in ["path", "query", "header", "cookie"]:
        for pt in flat:
            var p = pt[0]
            if p.security:
                continue
            if p.model and p.source == src:
                validated = true
                if not p.hidden:
                    for mp in move model_params(p, pt[1], comps):
                        params.append(mp)
                continue
            if p.source != src or listed.contains(src + " " + p.name):
                continue
            listed.append(src + " " + p.name)
            validated = true
            if p.hidden:
                continue
            var required = p.source == "path" or not p.has_default and not p.has_value_default
            var schema = param_schema(p, pt[1], comps)
            var pm: dict[str, Json] = {
                "name": JsonStr(p.name),
                "in": JsonStr(p.source),
                "required": JsonBool(required),
                "schema": schema,
            }
            # FastAPI repeats these on the parameter
            for key in ["description", "deprecated"]:
                match p.cons.get(key):
                    case Some(v):
                        pm[key] = v.clone()
                    case None:
                        pass
            match p.openapi_examples:
                case JsonNull:
                    pass
                case _:
                    pm["examples"] = p.openapi_examples.clone()
            params.append(JsonObject(pm))
    var embedded: dict[str, Json] = {}
    var ereq: list[Json] = []
    for p in r.params:
        if p.source == "body":
            validated = true
            var required = p.ty.kind != "option"
            var bs = JsonObject({}) if is_any_type(p.ty, r.types) else with_title(with_constraints(schema_of(p.ty, r.types, comps), p.cons), py_title(p.name))
            if p.embed:
                # FastAPI's: the members in a model of their own
                embedded[p.name] = bs
                if required:
                    ereq.append(JsonStr(p.name))
                continue
            bodies.append(request_body(bs, required, p.openapi_examples))
    # form fields and files: one form model as its own schema, else a
    # model of the fields (multipart when there is a file)
    var formed: dict[str, Json] = {}
    var freq: list[Json] = []
    var multipart = false
    var form_models: list[Param] = []
    for p in r.params:
        if p.source != "form" and p.source != "file":
            continue
        validated = true
        if p.source == "file":
            multipart = true
        if p.model and short(p.ty.name) == "OAuth2PasswordRequestForm":
            # a class FastAPI takes through Depends(): its fields, not a model
            match r.types.classes.get(p.ty.name):
                case Some(c):
                    for f in c.fields:
                        var fs = schema_of(f[1], r.types, comps)
                        match c.constraints.get(f[0]):
                            case Some(ct):
                                try:
                                    fs = with_constraints(fs, json_loads(ct))
                                except ValueError:
                                    pass
                            case None:
                                pass
                        if f[0] == "password" or f[0] == "client_secret":
                            fs = with_member(fs, "format", JsonStr("password"))
                        var has_default = false
                        match c.defaults.get(f[0]):
                            case Some(d):
                                has_default = true
                                try:
                                    var dj = json_loads(d)
                                    match dj:
                                        case JsonNull:
                                            pass
                                        case _:
                                            fs = with_default(fs, dj)
                                except ValueError:
                                    pass
                            case None:
                                pass
                        formed[f[0]] = with_title(fs, py_title(f[0]))
                        if not has_default:
                            freq.append(JsonStr(f[0]))
                case None:
                    pass
            continue
        if p.model:
            form_models.append(p.clone())
            continue
        var fs = file_schema(p.ty) if p.source == "file" else with_constraints(schema_of(p.ty, r.types, comps), p.cons)
        var required = not p.has_value_default
        if p.has_value_default:
            match p.value_default:
                case JsonNull:
                    pass
                case _:
                    fs = with_default(fs, p.value_default)
        formed[p.name] = with_title(fs, py_title(p.name))
        if required:
            freq.append(JsonStr(p.name))
    var media = "multipart/form-data" if multipart else "application/x-www-form-urlencoded"
    if len(form_models) == 1 and len(formed) == 0:
        var mp = form_models[0]
        var mt = mp.ty.args[0] if mp.ty.kind == "option" else mp.ty
        bodies.append(form_body(media, schema_of(mt, r.types, comps), mp.ty.kind != "option"))
    elif len(form_models) > 0 or len(formed) > 0:
        # FastAPI's: the models' schemas all of them, the fields its own
        var all_of: list[Json] = []
        for mp in form_models:
            var mt = mp.ty.args[0] if mp.ty.kind == "option" else mp.ty
            all_of.append(schema_of(mt, r.types, comps))
        var key = "Body_" + operation_id(r)
        var any_required = len(freq) > 0 or len(form_models) > 0
        var body: dict[str, Json] = {"properties": JsonObject(formed), "type": JsonStr("object")}
        if len(all_of) > 0:
            body["allOf"] = JsonArray(all_of)
        if len(freq) > 0:
            body["required"] = JsonArray(freq)
        body["title"] = JsonStr(key)
        comps[key] = float_bounds(JsonObject(body))
        bodies.append(form_body(media, schema_ref(key), any_required))
    if len(embedded) > 0:
        var key = "Body_" + operation_id(r)
        var body: dict[str, Json] = {"properties": JsonObject(embedded), "type": JsonStr("object")}
        var required = len(ereq) > 0
        if required:
            body["required"] = JsonArray(ereq)
        body["title"] = JsonStr(key)
        comps[key] = float_bounds(JsonObject(body))
        bodies.append(request_body(schema_ref(key), required, JsonNull))
    if len(params) > 0:
        members["parameters"] = JsonArray(params)
    for b in move bodies:
        members["requestBody"] = b
    var responses: dict[str, Json] = {}
    var ok_desc = JsonObject({"description": JsonStr(r.op.response_description)})
    if r.result_type.kind == "iterator":
        # a stream: its items' schema (FastAPI's `itemSchema`)
        var it = r.result_type.args[0]
        var typed = not is_any_type(it, r.types) and not (it.kind == "class" and short(it.name) == "ServerSentEvent")
        var item = schema_of(it, r.types, comps) if typed else JsonObject({})
        if r.media == "text/event-stream":
            var data = JsonObject({"type": JsonStr("string")})
            if typed:
                data = JsonObject(
                    {"type": JsonStr("string"), "contentMediaType": JsonStr("application/json"), "contentSchema": item},
                )
            var props = JsonObject(
                {"data": data, "event": JsonObject({"type": JsonStr("string")}), "id": JsonObject({"type": JsonStr("string")}), "retry": JsonObject({"type": JsonStr("integer"), "minimum": JsonInt(0)})},
            )
            var es: dict[str, Json] = {"type": JsonStr("object"), "properties": props}
            if typed:
                es["required"] = JsonArray([JsonStr("data")])
            ok_desc = JsonObject(
                {"description": JsonStr(r.op.response_description), "content": JsonObject({"text/event-stream": JsonObject({"itemSchema": JsonObject(es)})})},
            )
        else:
            ok_desc = JsonObject(
                {"description": JsonStr(r.op.response_description), "content": JsonObject({"application/jsonl": JsonObject({"itemSchema": item})})},
            )
    elif r.media != "":
        ok_desc = JsonObject(
            {"description": JsonStr(r.op.response_description), "content": JsonObject({r.media: JsonObject({"schema": JsonObject({"type": JsonStr("string")})})})},
        )
    elif r.out.kind == "class" and r.out.name == "Response":
        # a Response: its content is the handler's own
        ok_desc = JsonObject(
            {"description": JsonStr(r.op.response_description), "content": JsonObject({"application/json": JsonObject({"schema": JsonObject({})})})},
        )
    elif r.out.kind != "none" and r.status != 204:
        # a declared type's schema, titled as FastAPI titles a response
        # that is not a model; Json (an untyped Python result): any
        var rs = JsonObject({})
        if not is_any_type(r.out, r.out_types):
            rs = with_title(
                schema_of(r.out, r.out_types, comps),
                "Response " + py_title(operation_id(r)),
            )
        ok_desc = JsonObject(
            {"description": JsonStr(r.op.response_description), "content": JsonObject({"application/json": JsonObject({"schema": rs})})},
        )
    responses[str(r.status)] = ok_desc
    match r.op.responses:
        case JsonObject(extra):
            for k in extra:
                responses[k] = extra[k].clone()
        case _:
            pass
    if validated:
        responses["422"] = JsonObject(
            {"description": JsonStr("Validation Error"), "content": JsonObject({"application/json": JsonObject({"schema": JsonObject({"$ref": JsonStr("#/components/schemas/HTTPValidationError")})})})},
        )
    members["responses"] = JsonObject(responses)
    var schemes: dict[str, Json] = {}
    var sseen: list[int] = []
    route_security(r, providers, sseen, schemes)
    if len(schemes) > 0:
        members["security"] = JsonArray([JsonObject({k: JsonArray([])}) for k in schemes])
    return JsonObject(members)

def model_params(p: Param, ts: TypeSet, comps: var dict[str, Json]) -> list[Json]:
    """A parameter model's fields as parameters, as FastAPI lists them.

    p: the parameter.
    ts: the classes and enums.
    comps: the components.
    returns: the parameter objects.
    """
    var out: list[Json] = []
    var mt = p.ty.args[0] if p.ty.kind == "option" else p.ty
    match ts.classes.get(mt.name):
        case Some(c):
            for f in c.fields:
                var name = f[0]
                if p.source == "header" and p.convert_underscores:
                    name = name.replace("_", "-")
                var s = schema_of(f[1], ts, comps)
                match c.constraints.get(f[0]):
                    case Some(ct):
                        try:
                            s = with_constraints(s, json_loads(ct))
                        except ValueError:
                            pass
                    case None:
                        pass
                var required = p.ty.kind != "option"
                match c.defaults.get(f[0]):
                    case Some(d):
                        required = false
                        try:
                            var dj = json_loads(d)
                            match dj:
                                case JsonNull:
                                    pass
                                case _:
                                    s = with_default(s, dj)
                        except ValueError:
                            pass
                    case None:
                        pass
                out.append(
                    JsonObject({"name": JsonStr(name), "in": JsonStr(p.source), "required": JsonBool(required), "schema": with_title(s, py_title(f[0]))}),
                )
        case None:
            pass
    return out

def file_schema(t: TType) -> Json:
    """A file parameter's schema (FastAPI's: a string of octets), a list's
    or an Option's of one.

    t: its type.
    returns: the schema.
    """
    if t.kind == "option":
        return JsonObject(
            {"anyOf": JsonArray([file_schema(t.args[0]), JsonObject({"type": JsonStr("null")})])},
        )
    if t.kind == "list":
        return JsonObject({"items": file_schema(t.args[0]), "type": JsonStr("array")})
    return JsonObject(
        {"type": JsonStr("string"), "contentMediaType": JsonStr("application/octet-stream")},
    )

def form_body(media: str, schema: Json, required: bool) -> Json:
    """A form's request body object.

    media: its media type.
    schema: its schema.
    required: whether it is required.
    returns: it.
    """
    var m: dict[str, Json] = {
        "content": JsonObject({media: JsonObject({"schema": schema.clone()})}),
    }
    if required:
        m["required"] = JsonBool(true)
    return JsonObject(m)

def request_body(schema: Json, required: bool, examples: Json) -> Json:
    """A request body object (FastAPI writes `required` when it is).

    schema: the body's schema.
    required: whether the body is required.
    examples: its named examples (null: none).
    returns: it.
    """
    var media: dict[str, Json] = {"schema": schema.clone()}
    match examples:
        case JsonNull:
            pass
        case _:
            media["examples"] = examples.clone()
    var m: dict[str, Json] = {"content": JsonObject({"application/json": JsonObject(media)})}
    if required:
        m["required"] = JsonBool(true)
    return JsonObject(m)

def route_security(r: Route, providers: list[Route], seen: var list[int], out: var dict[str, Json]):
    """The security schemes a route's dependencies check (each once).

    r: the route.
    providers: the app's dependencies.
    seen: the dependencies already visited.
    out: the schemes, by name.
    """
    match r.security:
        case JsonObject(schemes):
            for k in schemes:
                if not out.contains(k):
                    out[k] = schemes[k].clone()
        case _:
            pass
    var deps = r.pre.clone()
    for p in r.params:
        if p.source == "dep":
            deps.append(p.dep)
    for i in deps:
        if not seen.contains(i):
            seen.append(i)
            route_security(providers[i], providers, seen, out)

def operation_id(r: Route) -> str:
    """A route's operation id: its own (`operation_id`), else FastAPI's:
    the handler's name and the path with every character but letters,
    digits and `_` as `_`, then the method.

    r: the route.
    returns: the id.
    """
    if r.op.operation_id != "":
        return r.op.operation_id
    var out = ""
    for c in r.name + r.path_format:
        var ok = (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or (c >= '0' and c <= '9') or c == '_' or int(c) > 127
        out += str(c) if ok else "_"
    return out + "_" + r.method.lower()

def openapi_doc(
    info: Json,
    routes: list[Route],
    providers: list[Route] = [],
    tags: Json = JsonNull,
) -> Json:
    """The OpenAPI 3.1 document of a set of routes.

    info: the info object (title, version, ...).
    routes: the routes.
    providers: the app's dependencies (their parameters are the routes').
    tags: the tags' descriptions (null: none).
    returns: the document.
    """
    var comps: dict[str, Json] = {}
    var keys: list[str] = []
    var ops: list[dict[str, Json]] = []
    var any_validated = false
    for r in routes:
        if not r.op.include_in_schema:
            continue
        var op = operation(r, comps, providers)
        var key = r.method.lower()
        var found = -1
        for i in range(len(keys)):
            if keys[i] == r.path_format:
                found = i
        if found < 0:
            keys.append(r.path_format)
            ops.append({key: op})
        else:
            ops[found][key] = op
        var fl: list[(Param, TypeSet)] = []
        var sn: list[int] = []
        flat_params(r, providers, sn, fl)
        for f in fl:
            if not f[0].security:
                any_validated = true
        for p in r.params:
            if p.source == "body":
                any_validated = true
    if any_validated:
        var vs = validation_schemas()
        for k in vs:
            comps[k] = vs[k].clone()
    var all_schemes: dict[str, Json] = {}
    for r in routes:
        if r.op.include_in_schema:
            var sseen: list[int] = []
            route_security(r, providers, sseen, all_schemes)
    var path_objs: dict[str, Json] = {}
    var i = 0
    for o in move ops:
        path_objs[keys[i]] = JsonObject(o)
        i += 1
    var doc: dict[str, Json] = {
        "openapi": JsonStr("3.1.0"),
        "info": info.clone(),
        "paths": JsonObject(path_objs),
    }
    var components: dict[str, Json] = {}
    if len(comps) > 0:
        components["schemas"] = JsonObject(comps)
    if len(all_schemes) > 0:
        components["securitySchemes"] = JsonObject(all_schemes)
    if len(components) > 0:
        doc["components"] = JsonObject(components)
    match tags:
        case JsonNull:
            pass
        case _:
            doc["tags"] = tags.clone()
    return JsonObject(doc)

def docs_page(
    title: str,
    openapi_url: str = "/openapi.json",
    oauth2_redirect_url: str = "/docs/oauth2-redirect",
) -> str:
    """The docs page: FastAPI's Swagger UI page, byte for byte.

    title: the API's title.
    openapi_url: where the OpenAPI document is.
    oauth2_redirect_url: Swagger UI's OAuth2 redirect page ("": none).
    returns: the HTML.
    """
    var h = "\n    <!DOCTYPE html>\n    <html>\n    <head>\n    <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">\n    <link type=\"text/css\" rel=\"stylesheet\" href=\"https://cdn.jsdelivr.net/npm/swagger-ui-dist@5/swagger-ui.css\">\n    <link rel=\"shortcut icon\" href=\"https://fastapi.tiangolo.com/img/favicon.png\">\n    <title>@TITLE@</title>\n    </head>\n    <body>\n    <div id=\"swagger-ui\">\n    </div>\n    <script src=\"https://cdn.jsdelivr.net/npm/swagger-ui-dist@5/swagger-ui-bundle.js\"></script>\n    <!-- `SwaggerUIBundle` is now available on the page -->\n    <script>\n    const ui = SwaggerUIBundle({\n        url: '@URL@',\n    \"dom_id\": \"#swagger-ui\",\n\"layout\": \"BaseLayout\",\n\"deepLinking\": true,\n\"showExtensions\": true,\n\"showCommonExtensions\": true,\n"
    if oauth2_redirect_url != "":
        h += "oauth2RedirectUrl: window.location.origin + '" + oauth2_redirect_url + "',"
    h += "\n    presets: [\n        SwaggerUIBundle.presets.apis,\n        SwaggerUIBundle.SwaggerUIStandalonePreset\n        ],\n    })\n    </script>\n    </body>\n    </html>\n    "
    return h.replace("@TITLE@", title + " - Swagger UI").replace("@URL@", openapi_url)

def redoc_page(title: str, openapi_url: str = "/openapi.json") -> str:
    """The ReDoc page, FastAPI's byte for byte.

    title: the API's title.
    openapi_url: where the OpenAPI document is.
    returns: the HTML.
    """
    return "\n    <!DOCTYPE html>\n    <html>\n    <head>\n    <title>@TITLE@</title>\n    <!-- needed for adaptive design -->\n    <meta charset=\"utf-8\"/>\n    <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n    \n    <link href=\"https://fonts.googleapis.com/css?family=Montserrat:300,400,700|Roboto:300,400,700\" rel=\"stylesheet\">\n    \n    <link rel=\"shortcut icon\" href=\"https://fastapi.tiangolo.com/img/favicon.png\">\n    <!--\n    ReDoc doesn't change outer page styles\n    -->\n    <style>\n      body {\n        margin: 0;\n        padding: 0;\n      }\n    </style>\n    </head>\n    <body>\n    <noscript>\n        ReDoc requires Javascript to function. Please enable it to browse the documentation.\n    </noscript>\n    <redoc spec-url=\"@URL@\"></redoc>\n    <script src=\"https://cdn.jsdelivr.net/npm/redoc@2/bundles/redoc.standalone.js\"> </script>\n    </body>\n    </html>\n    ".replace("@TITLE@", title + " - ReDoc").replace(
        "@URL@",
        openapi_url,
    )

def oauth2_redirect_page() -> str:
    """Swagger UI's OAuth2 redirect page, FastAPI's byte for byte.

    returns: the HTML.
    """
    return "\n    <!doctype html>\n    <html lang=\"en-US\">\n    <head>\n        <title>Swagger UI: OAuth2 Redirect</title>\n    </head>\n    <body>\n    <script>\n        'use strict';\n        function run () {\n            var oauth2 = window.opener.swaggerUIRedirectOauth2;\n            var sentState = oauth2.state;\n            var redirectUrl = oauth2.redirectUrl;\n            var isValid, qp, arr;\n\n            if (/code|token|error/.test(window.location.hash)) {\n                qp = window.location.hash.substring(1).replace('?', '&');\n            } else {\n                qp = location.search.substring(1);\n            }\n\n            arr = qp.split(\"&\");\n            arr.forEach(function (v,i,_arr) { _arr[i] = '\"' + v.replace('=', '\":\"') + '\"';});\n            qp = qp ? JSON.parse('{' + arr.join() + '}',\n                    function (key, value) {\n                        return key === \"\" ? value : decodeURIComponent(value);\n                    }\n            ) : {};\n\n            isValid = qp.state === sentState;\n\n            if ((\n              oauth2.auth.schema.get(\"flow\") === \"accessCode\" ||\n              oauth2.auth.schema.get(\"flow\") === \"authorizationCode\" ||\n              oauth2.auth.schema.get(\"flow\") === \"authorization_code\"\n            ) && !oauth2.auth.code) {\n                if (!isValid) {\n                    oauth2.errCb({\n                        authId: oauth2.auth.name,\n                        source: \"auth\",\n                        level: \"warning\",\n                        message: \"Authorization may be unsafe, passed state was changed in server. The passed state wasn't returned from auth server.\"\n                    });\n                }\n\n                if (qp.code) {\n                    delete oauth2.state;\n                    oauth2.auth.code = qp.code;\n                    oauth2.callback({auth: oauth2.auth, redirectUrl: redirectUrl});\n                } else {\n                    let oauthErrorMsg;\n                    if (qp.error) {\n                        oauthErrorMsg = \"[\"+qp.error+\"]: \" +\n                            (qp.error_description ? qp.error_description+ \". \" : \"no accessCode received from the server. \") +\n                            (qp.error_uri ? \"More info: \"+qp.error_uri : \"\");\n                    }\n\n                    oauth2.errCb({\n                        authId: oauth2.auth.name,\n                        source: \"auth\",\n                        level: \"error\",\n                        message: oauthErrorMsg || \"[Authorization failed]: no accessCode received from the server.\"\n                    });\n                }\n            } else {\n                oauth2.callback({auth: oauth2.auth, token: qp, isValid: isValid, redirectUrl: redirectUrl});\n            }\n            window.close();\n        }\n\n        if (document.readyState !== 'loading') {\n            run();\n        } else {\n            document.addEventListener('DOMContentLoaded', function () {\n                run();\n            });\n        }\n    </script>\n    </body>\n    </html>\n        "
