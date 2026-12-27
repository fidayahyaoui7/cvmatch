"""Anonymisation : retire les donnees personnelles avant stockage ou envoi au LLM."""
import re

EMAIL = re.compile(r"[\w.+-]+@[\w-]+\.[\w.-]+")
PHONE = re.compile(
    r"(?<![\w+])\+\d{1,3}(?:[\s.-]?\(0\))?(?:[\s.-]?\d){7,11}(?!\d)"   # international
    r"|(?<!\d)0[1-9](?:[\s.-]?\d{2}){4}(?!\d)"                          # France
    r"|(?<!\d)\d{2}[\s.]?\d{3}[\s.]?\d{3}(?!\d)")                       # Tunisie
PROFILE_URL = re.compile(
    r"(?:https?://)?(?:[\w-]+\.)?(?:linkedin\.com|github\.com|gitlab\.com)/(?:in/|pub/)?[\w./%-]+",
    re.IGNORECASE)


def anonymize(text):
    text = EMAIL.sub("[EMAIL]", text)
    text = PROFILE_URL.sub("[LIEN]", text)
    return PHONE.sub("[TEL]", text)
