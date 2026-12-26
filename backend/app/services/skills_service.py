"""Extraction des competences par dictionnaire (taxonomie + alias) avec preuve."""
import json
import re
from pathlib import Path

DATA = Path(__file__).parent.parent / "data"
TAXO = json.loads((DATA / "skills.json").read_text(encoding="utf-8-sig"))
CATEGORIES = json.loads((DATA / "categories.json").read_text(encoding="utf-8-sig"))
CATEGORY_OF = {s: c for c, skills in CATEGORIES.items() for s in skills}

LEVEL_EXPERT = re.compile(r"\b(expert|avanc[ée]|senior|confirm[ée] depuis|ma[iî]trise parfaite)\b", re.I)
LEVEL_JUNIOR = re.compile(r"\b(notions?|d[ée]butant|junior|bases?|initiation|d[ée]couverte)\b", re.I)


def _pattern(alias):
    # mot entier : "js" ne doit pas etre trouve dans "json"
    return re.compile(rf"(?<![\w+#]){re.escape(alias)}(?![\w+#])", re.I)


def _first_match(text, skill):
    for alias in TAXO[skill]:
        m = _pattern(alias).search(text)
        if m:
            return m
    return None


def _sentence(text, m):
    start = max(text.rfind("\n", 0, m.start()), text.rfind(". ", 0, m.start()))
    ends = [e for e in (text.find("\n", m.end()), text.find(". ", m.end())) if e != -1]
    end = min(ends) if ends else len(text)
    return text[start + 1:end].strip(" -•\t")[:200]


def guess_level(evidence):
    if not evidence:
        return "confirmé"
    if LEVEL_EXPERT.search(evidence):
        return "expert"
    if LEVEL_JUNIOR.search(evidence):
        return "junior"
    return "confirmé"


def extract_by_dictionary(text):
    """Noms canoniques des competences trouvees (ordre de la taxonomie)."""
    return [s for s in TAXO if _first_match(text, s)]


def extract_with_evidence(text):
    """Comme extract_by_dictionary, avec la phrase-preuve et le niveau estime."""
    out = []
    for skill in TAXO:
        m = _first_match(text, skill)
        if m:
            proof = _sentence(text, m)
            out.append({"name": skill, "level": guess_level(proof), "evidence": proof})
    return out


def order_by_position(text, skills):
    """Trie les competences d'une offre par place dans le texte : le plus tot = le plus important."""
    def pos(skill):
        m = _first_match(text, skill) if skill in TAXO else None
        return m.start() if m else len(text) + 1
    return sorted(skills, key=pos)
