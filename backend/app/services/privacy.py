"""Anonymisation : retire les donnees personnelles avant stockage ou envoi au LLM."""
import re

EMAIL = re.compile(r"[\w.+-]+@[\w-]+\.[\w.-]+")
PHONE = re.compile(r"(?<!\d)(?:\+216[\s.-]?)?\d{2}[\s.]?\d{3}[\s.]?\d{3}(?!\d)")
PROFILE_URL = re.compile(
    r"(?:https?://)?(?:[\w-]+\.)?(?:linkedin\.com|github\.com|gitlab\.com)/(?:in/|pub/)?[\w./%-]+",
    re.IGNORECASE)


def anonymize(text):
    text = EMAIL.sub("[EMAIL]", text)
    text = PROFILE_URL.sub("[LIEN]", text)
    return PHONE.sub("[TEL]", text)
