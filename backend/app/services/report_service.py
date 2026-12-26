"""US8 : export du rapport d'analyse en PDF (reportlab)."""
import io
from xml.sax.saxutils import escape

from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer


def build_report(title, cv_filename, match, advice):
    buf = io.BytesIO()
    doc = SimpleDocTemplate(buf, pagesize=A4, title="Rapport CVMatch")
    st = getSampleStyleSheet()
    e = lambda s: escape(str(s))
    out = [Paragraph("Rapport CVMatch", st["Title"]),
           Paragraph(f"Offre : {e(title)}<br/>CV : {e(cv_filename)}", st["Normal"]),
           Spacer(1, 12), Paragraph(f"Score de correspondance : {match['score']:.0f} / 100", st["Heading2"])]
    for cat, v in match["breakdown"].items():
        out.append(Paragraph(f"- {e(cat)} : {v:.0f}%", st["Normal"]))
    out += [Spacer(1, 8), Paragraph("Compétences acquises", st["Heading3"]),
            Paragraph(e(", ".join(match["matched"]) or "aucune"), st["Normal"]),
            Paragraph("Compétences manquantes", st["Heading3"])]
    for g in match["missing"]:
        out.append(Paragraph(f"- {e(g['name'])} (importance {g['importance']:.0%})", st["Normal"]))
    if advice:
        out.append(Paragraph("Recommandations", st["Heading3"]))
        for a in advice["advice"]:
            out.append(Paragraph(f"<b>{e(a['title'])}</b> ({e(a['priority'])})<br/>{e(a['action'])}"
                                 + (f"<br/><i>{e(a['example'])}</i>" if a.get("example") else ""),
                                 st["Normal"]))
            out.append(Spacer(1, 4))
    doc.build(out)
    return buf.getvalue()
