"""sql_databases/tutorial001: heroes in SQLite (patsql, SQLModel's way)."""

from patapi.app import App, HTTPException, dep, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonBool, JsonObject
from patsql.engine import Engine, create_engine, create_all
from patsql.session import Session, session_of
from patsql.schema import table_of
from patsql.query import select
from patsql.driver import DbError

@clone
class Hero:
    """A hero (a table).

    id: the key.
    name: the name.
    age: the age.
    secret_name: the secret name.
    """
    id: Option[int[primary_key=true]] = None
    name: str[index=true]
    age: Option[int[index=true]] = None
    secret_name: str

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

def create_hero(hero: Hero, session: Session) -> Hero throws DbError:
    """Create Hero.

    hero: the hero.
    session: the session.
    returns: the stored hero.
    throws DbError: the database's error.
    """
    var stored = session.add(hero)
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
    var probe: Option[Hero] = None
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
    app.post("/heroes/", create_hero, params = sess.clone())
    app.get("/heroes/?offset&limit", read_heroes, params = sess.clone())
    app.get("/heroes/{hero_id}", read_hero, params = sess.clone())
    app.delete("/heroes/{hero_id}", delete_hero, params = sess.clone())
    return app
