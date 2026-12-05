"""request_form_models/tutorial007: discriminated unions from a form."""

from patapi.app import App, param
from patapi.encoders import jsonable_encoder
from std.json import Json, JsonNull, JsonBool, JsonInt, JsonFloat, JsonStr, JsonArray, JsonObject

@clone
class Person:
    """A model.

    contact_type: its contact_type.
    name: its name.
    """
    contact_type: str[literal=["person"]]
    name: str

@clone
class Company:
    """A model.

    contact_type: its contact_type.
    company_name: its company_name.
    """
    contact_type: str[literal=["company"]]
    company_name: str

@clone
class Email:
    """A model.

    notification_type: its notification_type.
    email: its email.
    """
    notification_type: str[literal=["email"]]
    email: str

@clone
class SMS:
    """A model.

    notification_type: its notification_type.
    phone: its phone.
    """
    notification_type: str[literal=["sms"]]
    phone: str

@schema(discriminator="contact_type")
enum Contact:
    """A union.

    P: a Person.
    C: a Company.
    """
    P(Person)
    C(Company)

@schema(discriminator="notification_type")
enum Notification:
    """A union.

    E: a Email.
    S: a SMS.
    """
    E(Email)
    S(SMS)

def create_contact(contact: Contact, token: str, notification: Option[Notification] = None) -> Json:
    """Create Contact.

    contact: the contact.
    token: the token.
    notification: the notification.
    returns: them.
    """
    return JsonObject(
        {"contact": jsonable_encoder(contact), "notification": jsonable_encoder(notification), "token": JsonStr(token)},
    )

def make_app() -> App:
    """The app.

    returns: it.
    """
    var app = App()
    app.post(
        "/contacts/",
        create_contact,
        params = [param("contact", source = "form"), param("token", source = "form"), param("notification", source = "form")],
    )
    return app
