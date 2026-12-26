import os
import tempfile

# Avant d'importer l'application : base jetable, pas de LLM, pas de telechargement de modele.
_tmp = tempfile.mkdtemp()
os.environ["DATABASE_URL"] = "sqlite:///" + os.path.join(_tmp, "test.db").replace("\\", "/")
os.environ["CVMATCH_EMBEDDINGS"] = "off"
for k in ("LLM_KEY", "GROQ_API_KEY"):
    os.environ.pop(k, None)
os.environ["CVMATCH_NO_DOTENV"] = "1"
os.environ["RATE_HEAVY"] = "1000"
os.environ["RATE_GENERAL"] = "5000"
