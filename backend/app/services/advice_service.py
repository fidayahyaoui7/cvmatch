import os

from openai import OpenAI

from app.services.privacy import anonymize


def generate_advice(cv, offre, missing):
    prompt = f"""Tu es un coach carrière. Réponds en français, en 3 conseils courts.
Conseil 1 : mieux présenter UNIQUEMENT ce qui figure déjà dans le CV.
Conseils 2 et 3 : quoi apprendre et quel petit projet réaliser pour les compétences manquantes.
Interdit : proposer d'écrire dans le CV une compétence, un projet, un chiffre
ou une certification que la personne n'a pas encore.
CV : {anonymize(cv)}
Offre : {offre}
Compétences manquantes (NON acquises) : {', '.join(missing)}"""
    try:
        client = OpenAI(base_url="https://api.groq.com/openai/v1",
                        api_key=os.environ["GROQ_API_KEY"])
        answer = client.chat.completions.create(
            model="openai/gpt-oss-20b",
            temperature=0,
            messages=[{"role": "user", "content": prompt}],
        )
        return answer.choices[0].message.content
    except Exception as e:
        print("LLM indisponible :", type(e).__name__)
        return "\n".join(f"- Se former sur {m}." for m in missing)
