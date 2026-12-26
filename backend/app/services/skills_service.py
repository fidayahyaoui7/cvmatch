import json
import re
from pathlib import Path

PATH = Path(__file__).parent.parent / "data" / "skills.json"
TAXO = json.loads(PATH.read_text(encoding="utf-8-sig"))


def extract_by_dictionary(text):
    low = text.lower()
    found = []
    for skill, aliases in TAXO.items():
        for alias in aliases:
            # mot entier : "js" ne doit pas être trouvé dans "json"
            if re.search(rf"(?<![\w+#]){re.escape(alias)}(?![\w+#])", low):
                found.append(skill)
                break
    return found