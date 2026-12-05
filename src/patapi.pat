"""patapi demo: a small CRUD API over users.

pat run                 # serves on 127.0.0.1:8000 (docs: /docs)
"""

from app import App, HTTPException, Cors, get, post, delete
from http import Request, Response, text_response

@clone
class User:
    """A stored user.

    id: its id.
    name: its name.
    email: its e-mail address, when known.
    tags: its tags.
    """
    id: int
    name: str
    email: Option[str] = None
    tags: list[str]

@clone
class NewUser:
    """A user to create (the body of POST /users).

    name: the name.
    email: the e-mail address, when known.
    tags: the tags.
    """
    name: str
    email: Option[str] = None
    tags: list[str] = []

enum Order:
    """How a listing is sorted.

    by_id: by id.
    by_name: by name.
    """
    by_id
    by_name

var users: list[User] = [
    User(1, "ada", Some("ada@example.org"), ["admin"]),
    User(2, "grace", None, []),
]
var next_id = 3

def hello() -> str:
    """The root.

    returns: a greeting.
    """
    return "hello from patapi"

def get_user(id: int) -> User throws HTTPException:
    """One user.

    id: the user's id.
    returns: the user.
    throws HTTPException: 404 when there is none.
    """
    for u in users:
        if u.id == id:
            return u.clone()
    raise HTTPException(404, f"no user {id}")

def list_users(
    skip: int = 0,
    limit: int = 10,
    order: Order = by_id,
    tag: Option[str] = None,
) -> list[User]:
    """A page of users.

    skip: how many to skip.
    limit: how many to return at most.
    order: the sort order.
    tag: only the users with this tag.
    returns: the page.
    """
    var picked: list[User] = []
    for u in users:
        if tag.is_none() or u.tags.contains(tag.unwrap()):
            picked.append(u.clone())
    match order:
        case by_name:
            picked = sorted(picked, key = lambda u: u.name)
        case by_id:
            pass
    var out: list[User] = []
    for i in range(len(picked)):
        if i >= skip and len(out) < limit:
            out.append(picked[i].clone())
    return out

def create_user(u: NewUser) -> User:
    """Create a user.

    u: the new user.
    returns: the stored user.
    """
    var stored = User(next_id, u.name, u.email.clone(), u.tags.clone())
    next_id += 1
    users.append(stored.clone())
    return stored

def delete_user(id: int) -> none throws HTTPException:
    """Delete a user.

    id: the user's id.
    throws HTTPException: 404 when there is none.
    """
    var kept: list[User] = []
    for u in users:
        if u.id != id:
            kept.append(u.clone())
    if len(kept) == len(users):
        raise HTTPException(404, f"no user {id}")
    users = kept

def whoami(x_token: str, req: Request) -> Response throws HTTPException:
    """The caller, by its token header.

    x_token: the X-Token header.
    req: the request.
    returns: a text response.
    throws HTTPException: 401 for a bad token.
    """
    if x_token != "secret":
        raise HTTPException(401, "bad token", {"www-authenticate": "Token"})
    return text_response("you are the admin, calling " + req.path)

var app = App("patapi demo", "1.0.0", "A small CRUD API.")
app.get("/", hello)
app.get("/users/{id}", get_user, tags = ["users"])
app.get("/users?skip&limit&order&tag", list_users, tags = ["users"])
app.post("/users", create_user, status = 201, tags = ["users"])
app.delete("/users/{id}", delete_user, status = 204, tags = ["users"])
app.get("/me", whoami, headers = ["x-token"])
app.use_cors(Cors(origins = ["http://localhost:3000"]))

def main() throws IoError, ValueError:
    """Serve the demo app.

    throws IoError: the port is taken.
    throws ValueError: a route does not line up with its handler.
    """
    var port = 8000
    var args = argv()
    if len(args) > 0:
        port = args[0].parse_int().unwrap_or(8000)
    app.run("127.0.0.1", port)
