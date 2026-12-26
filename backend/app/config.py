"""Configuration lue dans les variables d'environnement (aucune cle dans le code)."""
import os
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent


def _load_dotenv():
    """Charge backend/.env s'il existe (sans ecraser les variables deja definies)."""
    env = BASE_DIR / ".env"
    if os.environ.get("CVMATCH_NO_DOTENV") or not env.exists():
        return
    for line in env.read_text(encoding="utf-8-sig").splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            key, value = line.split("=", 1)
            os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


_load_dotenv()

MAX_PDF_SIZE = 5 * 1024 * 1024          # 5 Mo (US1)
MIN_CV_CHARS = 80                        # en dessous : PDF scanne
MIN_OFFER_CHARS = 40
MAX_OFFER_CHARS = 8000


def llm_key():
    return os.environ.get("LLM_KEY") or os.environ.get("GROQ_API_KEY") or ""


def llm_url():
    return os.environ.get("LLM_URL", "https://api.groq.com/openai/v1")


def llm_model():
    return os.environ.get("LLM_MODEL", "openai/gpt-oss-20b")


def database_url():
    default = "sqlite:///" + str(BASE_DIR / "data" / "cvmatch.db").replace("\\", "/")
    return os.environ.get("DATABASE_URL", default)


def embeddings_enabled():
    return os.environ.get("CVMATCH_EMBEDDINGS", "on").lower() != "off"
