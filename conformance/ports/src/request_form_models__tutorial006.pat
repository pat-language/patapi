"""request_form_models/tutorial006: an optional discriminated union from a form."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Person:
    """A model.

    kind: its kind.
    name: its name.
    """
    kind: str[literal=["person"]]
    name: str

@clone
class Company:
    """A model.

    kind: its kind.
    company_name: its company_name.
    """
    kind: str[literal=["company"]]
    company_name: str

@schema(discriminator="kind")
enum Contact:
    """A union.

    P: a Person.
    C: a Company.
    """
    P(Person)
    C(Company)

def create_contact(contact: Option[Contact] = None) -> Json:
    """Create Contact.

    contact: the contact.
    returns: it.
    """
    return jsonable_encoder(contact)

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post("/contacts/", create_contact, params = [param("contact", source = "form")])
    return app
