import json
import os

from openai import OpenAI

from app.services.privacy import anonymize
from app.services.skills_service import TAXO, extract_by_dictionary

PROMPT = """Extrais les compétences techniques du texte. Réponds en JSON :
{"skills":[{"name":"...","evidence":"phrase exacte du texte"}]}
N'invente rien."""


def canonical(name):
    name = name.lower().strip()
    for skill, aliases in TAXO.items():
        if name in aliases:
            return skill
    return name


def extract_skills(text):
    text = anonymize(text)
    skills = extract_by_dictionary(text)
    try:
        client = OpenAI(base_url="https://api.groq.com/openai/v1",
                        api_key=os.environ["GROQ_API_KEY"])
        answer = client.chat.completions.create(
            model="openai/gpt-oss-20b",
            temperature=0,
            response_format={"type": "json_object"},
            messages=[{"role": "system", "content": PROMPT},
                      {"role": "user", "content": text[:12000]}],
        )
        for s in json.loads(answer.choices[0].message.content)["skills"]:
            name, proof = canonical(s["name"]), s["evidence"]
            # la preuve doit vraiment exister dans le texte
            if proof and proof.lower() in text.lower() and name not in skills:
                skills.append(name)
    except Exception as e:
        print("LLM indisponible :", type(e).__name__, e)
    return skills