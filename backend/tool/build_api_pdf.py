# Turns API_CODE_REFERENCE.md into VoltHub_API_Explained.pdf in
# the project folder, using headless Chrome.
#
# The sister of Flutter VoltHub\VoltHub\tool\build_reference_pdf.py: same look,
# different source. Edit the markdown, then run this.
#
#   pip install markdown
#   python tool/build_api_pdf.py

import re
import subprocess
import tempfile
from pathlib import Path

import markdown

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "API_CODE_REFERENCE.md"
OUT_DIR = ROOT
HTML = Path(tempfile.gettempdir()) / "volthub_api_reference.html"
PDF = OUT_DIR / "VoltHub_API_Explained.pdf"
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"

text = SRC.read_text(encoding="utf-8")

# Drop the markdown H1 + intro quote; the cover page replaces them.
text = re.sub(r"\A# .*?\n---\n", "", text, count=1, flags=re.S)

# python-markdown wants 4-space indents for nested lists.
text = re.sub(r"^   - ", "    - ", text, flags=re.M)

body = markdown.markdown(text, extensions=["tables", "fenced_code"])


# Give every numbered heading a stable id ("s5") and point the index at it.
def heading_id(match):
    tag, inner = match.group(1), match.group(2)
    plain = re.sub(r"<[^>]+>", "", inner)
    num = re.match(r"\s*(\d+(?:\.\d+)*)\.?\s", plain)
    if not num:
        return match.group(0)
    hid = "s" + num.group(1).replace(".", "-")
    return f'<{tag} id="{hid}">{inner}</{tag}>'


body = re.sub(r"<(h[234])>(.*?)</\1>", heading_id, body)

ids = set(re.findall(r'id="s([\d-]+)"', body))


def fix_link(match):
    """The index links are Arabic slugs; point them at the numbered ids instead."""
    target = match.group(1)
    digits = re.match(r"(\d+)", target)
    if not digits:
        return match.group(0)
    d = digits.group(1)
    for candidate in (d, f"{d[:-1]}-{d[-1]}" if len(d) > 1 else d):
        if candidate in ids:
            return f'href="#s{candidate}"'
    return match.group(0)


body = re.sub(r'href="#([^"]+)"', fix_link, body)

# Code inside table cells and paragraphs reads left to right.
body = body.replace("<code>", '<code dir="ltr">')

css = """
@page {
  size: A4;
  margin: 16mm 14mm 18mm 14mm;
  @bottom-center { content: "صفحة " counter(page) " من " counter(pages); font: 9pt 'Segoe UI', Tahoma, sans-serif; color: #697C86; }
  @bottom-left { content: "VoltHub API — الطبقات الأربع";font: 8.5pt 'Segoe UI', Tahoma, sans-serif; color: #97A6AE; }
}
@page :first { @bottom-center { content: none; } @bottom-left { content: none; } }

:root { --brand: #B35F0A; --ink: #101820; --soft: #37474F; --muted: #697C86; --line: #DCE4E8; --wash: #FBF0E4; --dark: #16232C; }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { direction: rtl; font-family: 'Segoe UI', Tahoma, 'Arial', sans-serif; font-size: 10pt; line-height: 1.65; color: var(--soft); margin: 0; }

.cover { height: 257mm; display: flex; flex-direction: column; justify-content: center; align-items: center; text-align: center;
  background: linear-gradient(180deg, #16232C, #0A1218); color: #E6EEF2; border-radius: 6mm; page-break-after: always; padding: 20mm; }
.cover svg { width: 34mm; height: 34mm; margin-bottom: 10mm; }
.cover h1 { font-size: 30pt; margin: 0 0 4mm; color: #fff; letter-spacing: -0.5px; direction: ltr; }
.cover .sub { font-size: 15pt; color: #E7913C; margin-bottom: 14mm; }
.cover .meta { font-size: 10.5pt; color: #BFCED6; line-height: 2; }
.cover .meta b { color: #fff; }

h2:first-of-type { page-break-before: auto; }
h2 { font-size: 17pt; color: var(--ink); border-bottom: 2.5px solid var(--brand); padding-bottom: 2mm; margin: 0 0 4mm; page-break-before: always; }

h3 { font-size: 13pt; color: var(--ink); margin: 7mm 0 2.5mm; padding: 1.5mm 3mm; background: var(--wash); border-right: 4px solid var(--brand); border-radius: 2px; page-break-after: avoid; }
h4 { font-size: 11pt; color: var(--brand); margin: 5mm 0 2mm; page-break-after: avoid; }
p { margin: 1.5mm 0 2.5mm; }
a { color: var(--brand); text-decoration: none; }
hr { display: none; }
strong { color: var(--ink); }

code { font-family: Consolas, 'Segoe UI', Tahoma, monospace; font-size: 8.8pt; background: #EEF2F4; color: #7A3E05; padding: 0.3mm 1.2mm; border-radius: 3px; unicode-bidi: isolate; direction: ltr; }
pre { direction: ltr; text-align: left; background: #F7F9FA; border: 1px solid var(--line); border-left: 3px solid var(--brand); border-radius: 4px; padding: 3mm 4mm; font-size: 8.4pt; line-height: 1.5; white-space: pre-wrap; word-break: break-word; page-break-inside: avoid; margin: 2.5mm 0 4mm; }
pre code { background: none; color: #101820; padding: 0; font-size: inherit; }

table { width: 100%; border-collapse: collapse; margin: 2.5mm 0 4.5mm; font-size: 9pt; page-break-inside: auto; }
thead { display: table-header-group; }
tr { page-break-inside: avoid; }
th { background: var(--dark); color: #fff; font-weight: 600; text-align: right; padding: 1.8mm 2.5mm; }
td { border-bottom: 1px solid var(--line); padding: 1.6mm 2.5mm; vertical-align: top; }
tbody tr:nth-child(even) td { background: #F7F9FA; }
td:first-child code { white-space: nowrap; font-weight: 600; }

blockquote { margin: 3mm 0; padding: 2.5mm 4mm; background: var(--wash); border-right: 4px solid var(--brand); color: var(--ink); page-break-inside: avoid; }
blockquote p { margin: 0; }
ul, ol { margin: 1.5mm 0 3mm; padding-right: 6mm; padding-left: 0; }
li { margin-bottom: 1.2mm; }
"""

logo = """<svg viewBox="0 0 100 100"><path fill="#E7913C" fill-rule="evenodd" d="M50 0 L93.3 25 L93.3 75 L50 100 L6.7 75 L6.7 25 Z M58.5 17 L33 54.5 L47 54.5 L42 84.5 L67.2 47 L53.2 47 Z"/></svg>"""

cover = f"""
<section class="cover">
  {logo}
  <h1>VoltHub API</h1>
  <div class="sub">شرح الطبقات الأربع ملف ملف</div>
  <div class="meta">
    Domain · Application · Infrastructure · VoltHubAPI<br>
    وظيفة كل طبقة · كل ملف ووش يسوي · كيف تلقى أي شي بسرعة<br>
    <b>٤ طبقات</b> — 198 ملف كود · 48 endpoint
  </div>
</section>
"""

html = f"""<!doctype html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8"><title>VoltHub API — شرح كامل</title>
<style>{css}</style></head><body>{cover}{body}</body></html>"""

HTML.write_text(html, encoding="utf-8")

subprocess.run(
    [
        CHROME,
        "--headless=new",
        "--disable-gpu",
        "--no-pdf-header-footer",
        f"--print-to-pdf={PDF}",
        HTML.as_uri(),
    ],
    check=True,
    capture_output=True,
)

print("wrote", PDF, PDF.stat().st_size, "bytes")
