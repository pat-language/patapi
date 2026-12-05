"""sql_databases/tutorial002: heroes in SQLite with input, output and
update models (SQLModel's inheritance as classes of their own: pat has
none; a partial update reads the fields the body sets)."""

from patapi.app import App, HTTPException, dep, param
from patapi.http import Request
from std.json import Json, JsonBool, JsonObject, json_loads
from patsql.engine import Engine, create_engine, create_all
from patsql.session import Session, session_of
from patsql.schema import table_of
from patsql.query import select
from patsql.driver import DbError

@clone
class Hero:
    """A hero (the table).

    name: the name.
    age: the age.
    id: the key.
    secret_name: the secret name.
    """
    name: str[index=true]
    age: Option[int[index=true]] = None
    id: Option[int[primary_key=true]] = None
    secret_name: str

@clone
class HeroPublic:
    """A hero as shown.

    name: the name.
    age: the age.
    id: the key.
    """
    name: str
    age: Option[int] = None
    id: int

@clone
class HeroCreate:
    """A hero to create.

    name: the name.
    age: the age.
    secret_name: the secret name.
    """
    name: str
    age: Option[int] = None
    secret_name: str

@clone
class HeroUpdate:
    """A hero's changes.

    name: the name.
    age: the age.
    secret_name: the secret name.
    """
    name: Option[str] = None
    age: Option[int] = None
    secret_name: Option[str] = None

var engines: list[Engine] = []

def engine() -> Engine:
    """The database (`sqlite:///database.db`), made once.

    returns: it.
    """
    if len(engines) == 0:
        try:
            engines.append(create_engine("sqlite:///database.db"))
        except ValueError as e:
            panic(e.message())
    return engines[0].clone()

def create_db_and_tables():
    """Create the tables."""
    try:
        create_all(engine(), [table_of(type_desc(Hero))])
    except DbError as e:
        panic(e.message())
    except ValueError as e:
        panic(e.message())

def get_session() -> Iterator[Session] throws DbError:
    """A session for the request, closed after it.

    returns: the session.
    throws DbError: the database refuses.
    """
    var session = session_of(engine())
    try:
        yield session.clone()
    finally:
        session.close()

def create_hero(hero: HeroCreate, session: Session) -> Hero throws DbError:
    """Create Hero.

    hero: the hero.
    session: the session.
    returns: the stored hero.
    throws DbError: the database's error.
    """
    var stored = session.add(Hero(hero.name, hero.age, None, hero.secret_name))
    session.commit()
    return stored

def read_heroes(
    session: Session,
    offset: int = 0,
    limit: int[le=100] = 100,
) -> list[Hero] throws DbError:
    """Read Heroes.

    session: the session.
    offset: the heroes skipped.
    limit: the heroes at most.
    returns: them.
    throws DbError: the database's error.
    """
    var heroes: list[Hero] = session.exec(
        select(table_of(type_desc(Hero))).offset(offset).limit(limit),
    )
    return heroes

def read_hero(hero_id: int, session: Session) -> Hero throws HTTPException, DbError:
    """Read Hero.

    hero_id: the id.
    session: the session.
    returns: the hero.
    throws HTTPException: an unknown hero.
    throws DbError: the database's error.
    """
    var hero: Option[Hero] = session.get(hero_id)
    match hero:
        case Some(h):
            return h.clone()
        case None:
            raise HTTPException(404, "Hero not found")

def update_hero(
    hero_id: int,
    hero: HeroUpdate,
    session: Session,
    request: Request,
) -> Hero throws HTTPException, DbError, ValueError:
    """Update Hero: the fields the body sets.

    hero_id: the id.
    hero: the changes.
    session: the session.
    request: the request (its body's keys: the fields set).
    returns: the stored hero.
    throws HTTPException: an unknown hero.
    throws DbError: the database's error.
    throws ValueError: never (the body parsed already).
    """
    var found: Option[Hero] = session.get(hero_id)
    match found:
        case Some(h):
            var db = h.clone()
            var body = json_loads(request.body)
            if body.get("name").is_some():
                match hero.name:
                    case Some(n):
                        db.name = n
                    case None:
                        pass
            if body.get("age").is_some():
                db.age = hero.age
            if body.get("secret_name").is_some():
                match hero.secret_name:
                    case Some(s):
                        db.secret_name = s
                    case None:
                        pass
            var stored = session.add(db)
            session.commit()
            return stored
        case None:
            raise HTTPException(404, "Hero not found")

def delete_hero(hero_id: int, session: Session) -> Json throws HTTPException, DbError:
    """Delete Hero.

    hero_id: the id.
    session: the session.
    returns: ok.
    throws HTTPException: an unknown hero.
    throws DbError: the database's error.
    """
    var hero: Option[Hero] = session.get(hero_id)
    match hero:
        case Some(h):
            session.delete(h)
            session.commit()
            return JsonObject({"ok": JsonBool(true)})
        case None:
            raise HTTPException(404, "Hero not found")

def make_app() -> App:
    """The app.

    returns: it.
    """
    var sess = [param("session", depends = [dep(get_session)])]
    var app = App()
    app.on_event("startup", create_db_and_tables)
    var public: list[HeroPublic] = []
    app.post("/heroes/", create_hero, params = sess.clone(), response_model = type_desc(HeroPublic))
    app.get(
        "/heroes/?offset&limit",
        read_heroes,
        params = sess.clone(),
        response_model = type_desc(public),
    )
    app.get(
        "/heroes/{hero_id}",
        read_hero,
        params = sess.clone(),
        response_model = type_desc(HeroPublic),
    )
    app.patch(
        "/heroes/{hero_id}",
        update_hero,
        params = sess.clone(),
        response_model = type_desc(HeroPublic),
    )
    app.delete("/heroes/{hero_id}", delete_hero, params = sess.clone())
    return app
