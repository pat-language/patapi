# names: json_parse json_string json_type_name
"""JSON for patapi: `json_parse` reads text into pat values (any), and
`json_string` writes any value out, walking its box (patapi.value).

Numbers parse as `int` when integral, else `float`. Serializing a class
instance writes its fields as a JSON object (read from its runtime
class data); a list as an array; a dict as an object; an enum as its
variant name (payloads as an array); anything else its display.
"""

from patdyn.dyn import jbox, junbox, jobj_new, jobj_set, value_tag, value_payload, value_str, value_list_len, value_list_kind, value_list_slot, value_list_slot_addr, value_dict_len, value_dict_kkind, value_dict_vkind, value_dict_key_slot, value_dict_key_slot_addr, value_dict_val_slot, value_dict_val_slot_addr, value_class_name, value_class_nfields, value_class_field_name, value_class_field_kind, value_class_field_slot, value_class_field_slot_addr, value_enum_name, TAG_INT, TAG_FLOAT, TAG_BOOL, TAG_STR, TAG_NONE, TAG_LIST, TAG_CLASS, TAG_DICT, TAG_CHAR, TAG_ENUM

def json_parse(s: str) -> int throws ValueError:
    """Parse JSON text into a pat value (any).

    s: the text.
    returns: the value.
    throws ValueError: the text is not JSON.
    """
    var p = JsonParser(s, 0)
    var v = p.parse_value()
    p.skip_ws()
    if not p.at_end():
        raise ValueError("trailing characters at position " + str(p.pos))
    return v

class JsonParser:
    """A recursive-descent JSON parser over a string.

    text: the input.
    pos: the cursor.
    """
    text: str
    pos: int

    def at_end(var self) -> bool:
        """Whether the cursor is at the end.

        returns: it.
        """
        return self.pos >= len(self.text)

    def peek(var self) -> char:
        """The current character.

        returns: it ('\\0' at the end).
        """
        if self.at_end():
            return '\0'
        return self.text[self.pos]

    def skip_ws(var self):
        """Skip whitespace."""
        while not self.at_end() and (self.peek() == ' ' or self.peek() == '\t' or self.peek() == '\n' or self.peek() == '\r'):
            self.pos += 1

    def expect(var self, c: char) throws ValueError:
        """Consume c or fail.

        c: the character.
        throws ValueError: not there.
        """
        if self.peek() != c:
            raise ValueError("expected '" + str(c) + "' at position " + str(self.pos))
        self.pos += 1

    def parse_value(var self) -> int throws ValueError:
        """Parse one JSON value.

        returns: it.
        throws ValueError: bad syntax.
        """
        self.skip_ws()
        var c = self.peek()
        match c:
            case '{':
                return self.parse_object()
            case '[':
                return self.parse_array()
            case '"':
                return jbox(self.parse_string())
            case 't':
                return self.parse_lit("true", jbox(true))
            case 'f':
                return self.parse_lit("false", jbox(false))
            case 'n':
                return self.parse_lit("null", jbox(none))
            case _:
                if c == '-' or (c >= '0' and c <= '9'):
                    return jbox(self.parse_number())
                raise ValueError("unexpected character at position " + str(self.pos))

    def parse_lit(var self, word: str, v: own int) -> int throws ValueError:
        """Parse a literal keyword.

        word: the keyword.
        v: its value.
        returns: the value.
        throws ValueError: not there.
        """
        if self.text[self.pos:self.pos + len(word)] != word:
            raise ValueError("bad literal at position " + str(self.pos))
        self.pos += len(word)
        return v

    def parse_number(var self) -> int throws ValueError:
        """Parse a number (int when integral, else float).

        returns: the number.
        throws ValueError: bad number.
        """
        var start = self.pos
        if self.peek() == '-':
            self.pos += 1
        while not self.at_end() and self.peek() >= '0' and self.peek() <= '9':
            self.pos += 1
        var is_float = false
        if not self.at_end() and self.peek() == '.':
            is_float = true
            self.pos += 1
            while not self.at_end() and self.peek() >= '0' and self.peek() <= '9':
                self.pos += 1
        if not self.at_end() and (self.peek() == 'e' or self.peek() == 'E'):
            is_float = true
            self.pos += 1
            if not self.at_end() and (self.peek() == '+' or self.peek() == '-'):
                self.pos += 1
            while not self.at_end() and self.peek() >= '0' and self.peek() <= '9':
                self.pos += 1
        var text = self.text[start:self.pos]
        if not is_float:
            return jbox(int(text))
        return jbox(float(text))

    def parse_string(var self) -> str throws ValueError:
        """Parse a string (with the JSON escapes).

        returns: it.
        throws ValueError: bad string.
        """
        self.expect('"')
        var out = ""
        while true:
            if self.at_end():
                raise ValueError("unterminated string")
            var c = self.text[self.pos]
            self.pos += 1
            if c == '"':
                return out
            if c == '\\':
                if self.at_end():
                    raise ValueError("unterminated escape")
                var e = self.text[self.pos]
                self.pos += 1
                match e:
                    case 'n':
                        out += "\n"
                    case 't':
                        out += "\t"
                    case 'r':
                        out += "\r"
                    case 'b':
                        out += "\\b"
                    case 'f':
                        out += "\\f"
                    case '/':
                        out += "/"
                    case '\\':
                        out += "\\"
                    case '"':
                        out += "\""
                    case 'u':
                        if self.pos + 4 > len(self.text):
                            raise ValueError("bad \\u escape")
                        var hex = self.text[self.pos:self.pos + 4]
                        self.pos += 4
                        out += char(parse_hex4(hex))
                    case _:
                        raise ValueError("bad escape '\\" + str(e) + "'")
            else:
                out += str(c)

    def parse_array(var self) -> int throws ValueError:
        """Parse an array.

        returns: the list.
        throws ValueError: bad syntax.
        """
        self.expect('[')
        var out: list[int] = []
        self.skip_ws()
        if self.peek() == ']':
            self.pos += 1
            return jbox(out)
        while true:
            out.append(self.parse_value())
            self.skip_ws()
            if self.peek() == ',':
                self.pos += 1
                continue
            self.expect(']')
            return jbox(out)

    def parse_object(var self) -> int throws ValueError:
        """Parse an object into a dict[str, any].

        returns: the dict.
        throws ValueError: bad syntax.
        """
        self.expect('{')
        var out: list[(str, int)] = []
        self.skip_ws()
        if self.peek() == '}':
            self.pos += 1
            return jbox(out)
        while true:
            self.skip_ws()
            var k = self.parse_string()
            self.skip_ws()
            self.expect(':')
            jobj_set(out, k, self.parse_value())
            self.skip_ws()
            if self.peek() == ',':
                self.pos += 1
                continue
            self.expect('}')
            return jbox(out)

def json_escape(s: str) -> str:
    """Escape a string for JSON output.

    s: the text.
    returns: the escaped text.
    """
    var out = ""
    for c in s:
        match c:
            case '"':
                out += "\\\""
            case '\\':
                out += "\\\\"
            case '\n':
                out += "\\n"
            case '\t':
                out += "\\t"
            case '\r':
                out += "\\r"
            case _:
                if c < ' ':
                    out += "\\u" + hex4(int(c))
                else:
                    out += str(c)
    return out

def parse_hex4(hex: str) -> int:
    """Four hex digits as a number.

    hex: the digits.
    returns: the value.
    """
    var v = 0
    for c in hex:
        v = v * 16 + hex_digit(c)
    return v

def hex_digit(c: char) -> int:
    """A hex digit's value.

    c: the digit.
    returns: 0..15.
    """
    if c >= '0' and c <= '9':
        return int(c) - int('0')
    if c >= 'a' and c <= 'f':
        return int(c) - int('a') + 10
    return int(c) - int('A') + 10

def hex4(n: int) -> str:
    """n as 4 hex digits.

    n: the number.
    returns: the digits.
    """
    var digits = "0123456789abcdef"
    var out = ""
    var v = n
    for i in range(4):
        out = str(digits[v % 16]) + out
        v = v / 16
    return out

def json_string(v: int) -> str:
    """Serialize a pat value to JSON (walking its box).

    v: the value (none, bool, int, float, str, char, list, dict, class
        instance, enum).
    returns: the JSON text.
    """
    unsafe:
        return json_box(v)

def json_box(addr: int) -> str:
    """Serialize the box at addr to JSON.

    addr: the box's address.
    returns: the JSON text.
    """
    var tag = value_tag(addr)
    if tag == 16:
        tag = TAG_LIST  # a tuple serializes as an array
    match tag:
        case 4:  # TAG_NONE
            return "null"
        case 2:  # TAG_BOOL
            return "true" if value_payload(addr) != 0 else "false"
        case 0:  # TAG_INT
            return str(value_payload(addr))
        case 1:  # TAG_FLOAT
            return json_float(value_float_at(addr + 16))
        case 3:  # TAG_STR
            return "\"" + json_escape(value_str(addr)) + "\""
        case 8:  # TAG_CHAR
            return "\"" + json_escape(str(char(value_payload(addr)))) + "\""
        case 5:  # TAG_LIST
            if is_jobj(addr):
                var n0 = value_list_len(addr)
                var parts2: list[str] = []
                var j = 0
                while j < n0:
                    var pair = value_list_slot(addr, j)
                    var ktext = json_box(value_list_slot(pair, 0))
                    var vslot = value_list_slot(pair, 1)
                    var vaddr = vslot
                    if value_tag(vslot) == TAG_INT:
                        vaddr = value_payload(vslot)
                    parts2.append(ktext + ":" + json_box(vaddr))
                    j += 1
                return "{" + join_comma(parts2) + "}"
            var n = value_list_len(addr)
            var kind = value_list_kind(addr)
            var parts: list[str] = []
            var i = 0
            while i < n:
                if kind == 'b':
                    parts.append(json_box(value_list_slot(addr, i)))
                else:
                    parts.append(json_slot(value_list_slot_addr(addr, i), kind))
                i += 1
            return "[" + join_comma(parts) + "]"
        case 6:  # TAG_CLASS
            var n = value_class_nfields(addr)
            var parts3: list[str] = []
            var m = 0
            while m < n:
                var name = value_class_field_name(addr, m)
                var kind = value_class_field_kind(addr, m)
                var ftext = json_box(value_class_field_slot(addr, m)) if kind == 'b' else json_slot(value_class_field_slot_addr(addr, m), kind)
                parts3.append("\"" + json_escape(name) + "\":" + ftext)
                m += 1
            return "{" + join_comma(parts3) + "}"
        case 10:  # TAG_ENUM
            return "\"" + json_escape(value_enum_name(addr)) + "\""
        case _:
            if tag >= 25 and tag <= 34:  # the fixed-width numeric kinds
                return str(value_payload(addr))
            return "null"

def json_slot(a: int, kind: char) -> str:
    """Serialize a raw slot (payload bits at address a) per its kind.

    a: the slot's address.
    kind: 'i', 'f', 'o', 'c'.
    returns: the JSON text.
    """
    unsafe:
        if kind == 'f':
            var fp: ptr[float] = ptr_at(a)
            return json_float(fp[0])
        if kind == 'o':
            var bp: ptr[int] = ptr_at(a)
            return "true" if bp[0] != 0 else "false"
        if kind == 'c':
            var cp: ptr[int] = ptr_at(a)
            return "\"" + json_escape(str(char(cp[0]))) + "\""
        var ip: ptr[int] = ptr_at(a)
        return str(ip[0])

def value_float_at(a: int) -> float:
    """The float at address a.

    a: the address.
    returns: the float.
    """
    unsafe:
        var fp: ptr[float] = ptr_at(a)
        return fp[0]

def value_payload_addr(addr: int) -> int:
    """The address of a box's payload word (for reading it as a float).

    addr: the box's address.
    returns: the word's address.
    """
    unsafe:
        return addr + 16

def json_float(f: float) -> str:
    """A float as JSON (whole numbers keep a `.0`).

    f: the number.
    returns: the text.
    """
    var s = str(f)
    if s.find(".") < 0 and s.find("e") < 0 and s.find("E") < 0 and s != "inf" and s != "-inf" and s != "nan":
        return s + ".0"
    return s

def join_comma(parts: list[str]) -> str:
    """Join with commas.

    parts: the parts.
    returns: the joined text.
    """
    var out = ""
    for i in range(len(parts)):
        if i > 0:
            out += ","
        out += parts[i]
    return out

def json_type_name(v: int) -> str:
    """The JSON Schema type name of a value (for OpenAPI).

    v: the value's box address (a prototype for a model class).
    returns: "object", "array", "string", "number", "integer",
        "boolean" or "null".
    """
    unsafe:
        var tag = value_tag(v)
        match tag:
            case 6:  # TAG_CLASS
                return "object"
            case 7:  # TAG_DICT
                return "object"
            case 5:  # TAG_LIST
                return "array"
            case 3:  # TAG_STR
                return "string"
            case 8:  # TAG_CHAR
                return "string"
            case 0:  # TAG_INT
                return "integer"
            case 1:  # TAG_FLOAT
                return "number"
            case 2:  # TAG_BOOL
                return "boolean"
            case _:
                if tag >= 25 and tag <= 31:  # the fixed-width int kinds
                    return "integer"
                if tag >= 32 and tag <= 34:  # the fixed-width float kinds
                    return "number"
                return "null"

def is_jobj(addr: int) -> bool:
    """Whether a list box is a JSON object (pairs of (str, JVal)).

    addr: the list box's address.
    returns: it.
    """
    unsafe:
        var n = value_list_len(addr)
        if n == 0:
            return false
        var i = 0
        while i < n:
            var e = value_list_slot(addr, i)
            if value_tag(e) != 16 or value_list_len(e) != 2 or value_tag(value_list_slot(e, 0)) != TAG_STR:
                return false
            i += 1
        return true

def any_as_float(v: int) -> float:
    """A JSON number value as a pat float.

    v: the value (an int or float box).
    returns: the float.
    """
    unsafe:
        var a = v
        if value_tag(a) == TAG_FLOAT:
            var fp: ptr[float] = ptr_at(a + 16)
            return fp[0]
        return float(value_payload(a))

def any_as_char(v: int) -> char:
    """A one-character string value as a pat char.

    v: the value (a str box).
    returns: the char.
    """
    unsafe:
        return value_str(v)[0]
