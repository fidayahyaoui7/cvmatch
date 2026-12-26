"""F1 : extraction du texte d'un PDF (pdfplumber, repli PyMuPDF si installe)."""
import io
import logging
import re

import pdfplumber

log = logging.getLogger("cvmatch.pdf")


def clean_text(t):
    t = t.replace(" ", " ")
    t = re.sub(r"-\n(\w)", r"\1", t)        # mots coupes en fin de ligne
    t = re.sub(r"[ \t]+", " ", t)
    t = re.sub(r"\n{3,}", "\n\n", t)
    return t.strip()


def is_pdf(data):
    return data[:5] == b"%PDF-"


def extract_text(pdf_bytes):
    parts = []
    try:
        with pdfplumber.open(io.BytesIO(pdf_bytes)) as pdf:
            for page in pdf.pages[:15]:                # limite : un CV n'a pas 200 pages
                parts.append(page.extract_text() or "")
    except Exception as e:
        log.warning("pdfplumber a echoue : %s", type(e).__name__)
    text = clean_text("\n".join(parts))
    if len(text) < 80:
        try:
            import fitz  # PyMuPDF
            doc = fitz.open(stream=pdf_bytes, filetype="pdf")
            text = clean_text("\n".join(p.get_text() for p in doc))
        except Exception:
            pass
    return text
