import re

EMAIL = re.compile(r"[\w.+-]+@[\w-]+\.[\w.-]+")
PHONE = re.compile(r"(?<!\d)(?:\+216[\s.-]?)?\d{2}[\s.]?\d{3}[\s.]?\d{3}(?!\d)")


def anonymize(text):
    text = EMAIL.sub("[EMAIL]", text)
    return PHONE.sub("[TEL]", text)