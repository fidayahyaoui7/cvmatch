"""Extraction des competences par dictionnaire (taxonomie + alias) avec preuve."""
import json
import re
from pathlib import Path

DATA = Path(__file__).parent.parent / "data"
TAXO = json.loads((DATA / "skills.json").read_text(encoding="utf-8-sig"))
CATEGORIES = json.loads((DATA / "categories.json").read_text(encoding="utf-8-sig"))
CATEGORY_OF = {s: c for c, skills in CATEGORIES.items() for s in skills}

LEVEL_EXPERT = re.compile(r"\b(expert[e]?|avanc[ée]e?|senior|ma[iî]trise (?:parfaite|avanc[ée]e))\b", re.I)
# "bases de donnees" n'est PAS un niveau debutant : on exige "les bases de", "connaissances de base"...
LEVEL_JUNIOR = re.compile(r"\b(notions?|d[ée]butant[e]?|junior|initiation|d[ée]couverte|"
                          r"les bases (?:de|en|du)|connaissances? de base)\b", re.I)

# Noms ambigus en francais/anglais : reconnus seulement avec la majuscule du produit.
CASE_SENSITIVE = {
    "vue": r"Vue(?!\s+d['’e])",       # "en vue de", "Vue d'ensemble" ne sont pas Vue.js
    "excel": r"(?:Excel|EXCEL)",            # "to excel in" n'est pas le tableur
}
_PATTERNS = {}


def _pattern(alias):
    """Mot entier : "js" n'est trouve ni dans "json" ni dans "Node.js"."""
    if alias not in _PATTERNS:
        body, flags = CASE_SENSITIVE.get(alias), 0
        if body is None:
            body, flags = re.escape(alias), re.I
        _PATTERNS[alias] = re.compile(rf"(?<![\w+#])(?<!\w\.){body}(?![\w+#])", flags)
    return _PATTERNS[alias]


def find_term(text, term):
    """Premiere occurrence de `term` (mot entier) dans le texte, ou None."""
    return _pattern(term).search(text)


def _matches(text, skill):
    return [m for alias in TAXO.get(skill, [skill]) for m in _pattern(alias).finditer(text)]


def first_match(text, skill):
    return min(_matches(text, skill), key=lambda m: m.start(), default=None)


def sentence(text, m):
    start = max(text.rfind("\n", 0, m.start()), text.rfind(". ", 0, m.start()))
    ends = [e for e in (text.find("\n", m.end()), text.find(". ", m.end())) if e != -1]
    end = min(ends) if ends else len(text)
    return text[start + 1:end].strip(" -•\t")[:200]


def _level_in(fragment):
    if LEVEL_EXPERT.search(fragment):
        return "expert"
    if LEVEL_JUNIOR.search(fragment):
        return "junior"
    return None


def guess_level(evidence, term=None):
    """Niveau de `term` : d'abord son morceau de phrase, sinon l'en-tete "Notions : a, b"."""
    if not evidence:
        return "confirmé"
    if term is None:
        return _level_in(evidence) or "confirmé"
    pattern = [_pattern(a) for a in TAXO.get(term, [term])]
    for clause in re.split(r"[,;|•]", evidence):
        if any(p.search(clause) for p in pattern):
            level = _level_in(clause)
            if level:
                return level
            break
    header = evidence.split(":", 1)[0] if ":" in evidence else ""
    return _level_in(header) or "confirmé"


def extract_by_dictionary(text):
    """Noms canoniques des competences trouvees (ordre de la taxonomie)."""
    return [s for s in TAXO if first_match(text, s)]


def extract_with_evidence(text):
    """Comme extract_by_dictionary, avec la phrase-preuve et le niveau estime."""
    out = []
    for skill in TAXO:
        m = first_match(text, skill)
        if m:
            proof = sentence(text, m)
            out.append({"name": skill, "level": guess_level(proof, skill), "evidence": proof})
    return out


def order_by_position(text, skills):
    """Trie les competences d'une offre par place dans le texte : le plus tot = le plus important."""
    def pos(skill):
        m = first_match(text, skill)
        return m.start() if m else len(text) + 1
    return sorted(skills, key=pos)


# ---------- competences "bonus" d'une offre ----------
BONUS = re.compile(r"\b(un plus|un atout|atouts?|appr[ée]ci[ée]e?s?|bonus|nice[ -]to[ -]have|"
                   r"optionnel(?:le)?s?|facultatif|facultative|is a plus|a plus)(?!\w)", re.I)
REQUIRED = re.compile(r"\b(requis(?:e|es)?|obligatoire|exig[ée]e?s?|indispensable|required|must[ -]have|"
                      r"missions?|profil|comp[ée]tences)\b", re.I)


def _segments(text):
    """Decoupe l'offre en (morceau, est_bonus). Un titre "Atouts :" vaut pour la liste qui suit."""
    in_bonus_section = False
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped:
            in_bonus_section = False
            continue
        if stripped.endswith(":") and len(stripped) <= 60:          # titre de section
            in_bonus_section = bool(BONUS.search(stripped))
            continue
        for seg in re.split(r"(?<=[.;!?])\s+|;", stripped):
            if BONUS.search(seg) and REQUIRED.search(seg):          # "Java requis, AWS un plus"
                for part in seg.split(","):
                    yield part, bool(BONUS.search(part))
            elif BONUS.search(seg):
                yield seg, True
            elif REQUIRED.search(seg) and seg.endswith(":"):
                in_bonus_section = False
            else:
                yield seg, in_bonus_section


def bonus_skills(text, skills):
    """Competences citees UNIQUEMENT comme un plus (jamais comme exigence)."""
    required, optional = set(), set()
    for segment, is_bonus in _segments(text):
        for skill in skills:
            if first_match(segment, skill):
                (optional if is_bonus else required).add(skill)
    return optional - required
