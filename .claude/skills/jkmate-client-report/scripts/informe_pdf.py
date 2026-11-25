"""Convierte los informes .md de un período a PDF, con gráficos SVG.

Uso:
    python -I informe_pdf.py <carpeta-del-periodo> <carpeta-de-salida>

Lee los .md de la carpeta del período y, si existe, `graficos.json` de la misma carpeta
(formato en references/graficos-ejemplo.json). Arma un HTML por informe y lo imprime a PDF con
Edge o Chrome en modo headless. Los .md no se modifican.

Tipos de gráfico:
- kpis:     reemplaza una tabla de 2 columnas (indicador | cantidad) por recuadros destacados.
- columnas: reemplaza una tabla por un gráfico de columnas verticales (una serie, en orden).
- barras:   gráfico de barras horizontales, desde una tabla o con datos en el JSON.
"""
import html
import json
import pathlib
import re
import shutil
import subprocess
import sys

ACCENT = "#1f4e79"
MUTED = "#b8c4d1"
TEXT = "#222"
SUB = "#666"
MX_FMT = True  # se ajusta según graficos.json ("formato_numeros": "mx" | "ar")


# ---------- números ----------

def num(s):
    s = re.sub(r"[^\d,.\-]", "", s)
    if MX_FMT:
        s = s.replace(",", "")
    else:
        s = s.replace(".", "").replace(",", ".")
    return float(s) if s not in ("", "-", ".") else None


def fmt(v):
    txt = f"{v:,.0f}" if float(v).is_integer() else f"{v:,.2f}"
    return txt if MX_FMT else txt.replace(",", "§").replace(".", ",").replace("§", ".")


# ---------- markdown mínimo ----------

def inline(t):
    t = html.escape(t, quote=False)
    t = re.sub(r"`([^`]+)`", r"<code>\1</code>", t)
    t = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", t)
    return re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1", t)


def md_to_html(md, charts):
    lines, out, i = md.splitlines(), [], 0
    while i < len(lines):
        ln = lines[i]
        m = re.match(r"^@@CHART(\d+)@@$", ln.strip())
        if m:
            out.append(charts[int(m.group(1))])
            i += 1
            continue
        m = re.match(r"^(#{1,4}) (.*)", ln)
        if m:
            lvl = len(m.group(1))
            out.append(f"<h{lvl}>{inline(m.group(2))}</h{lvl}>")
            i += 1
            continue
        if ln.startswith("|"):
            rows = []
            while i < len(lines) and lines[i].startswith("|"):
                rows.append([c.strip() for c in lines[i].strip().strip("|").split("|")])
                i += 1
            al = ["right" if c.endswith(":") else "left" for c in rows[1]]
            h = "<table><thead><tr>" + "".join(
                f'<th style="text-align:{a}">{inline(c)}</th>' for c, a in zip(rows[0], al)) + "</tr></thead><tbody>"
            for r in rows[2:]:
                h += "<tr>" + "".join(f'<td style="text-align:{a}">{inline(c)}</td>' for c, a in zip(r, al)) + "</tr>"
            out.append(h + "</tbody></table>")
            continue
        if re.match(r"^\s*- ", ln):
            items = []
            while i < len(lines) and re.match(r"^\s*- ", lines[i]):
                items.append(re.sub(r"^\s*- ", "", lines[i]))
                i += 1
            out.append("<ul>" + "".join(f"<li>{inline(x)}</li>" for x in items) + "</ul>")
            continue
        if re.match(r"^\d+\. ", ln):
            items = []
            while i < len(lines) and re.match(r"^\d+\. ", lines[i]):
                items.append(re.sub(r"^\d+\. ", "", lines[i]))
                i += 1
            out.append("<ol>" + "".join(f"<li>{inline(x)}</li>" for x in items) + "</ol>")
            continue
        if not ln.strip():
            i += 1
            continue
        para = [ln]
        i += 1
        while i < len(lines) and lines[i].strip() and not re.match(r"^(#|\||\s*- |\d+\. |@@CHART)", lines[i]):
            para.append(lines[i])
            i += 1
        out.append(f"<p>{inline(' '.join(para))}</p>")
    return "\n".join(out)


def find_table(md, first_header):
    """Devuelve (inicio, fin, filas) de la tabla cuya primera celda de encabezado es first_header."""
    lines = md.splitlines(keepends=True)
    pos = 0
    for k, ln in enumerate(lines):
        if ln.startswith("|") and ln.strip().strip("|").split("|")[0].strip() == first_header:
            j = k
            while j < len(lines) and lines[j].startswith("|"):
                j += 1
            rows = [[c.strip() for c in l.strip().strip("|").split("|")] for l in lines[k:j]]
            end = pos + sum(len(l) for l in lines[k:j])
            return pos, end, rows
        pos += len(ln)
    raise SystemExit(f"No encontré la tabla que empieza con '{first_header}'")


def col(rows, name):
    try:
        return rows[0].index(name)
    except ValueError:
        raise SystemExit(f"La tabla no tiene la columna '{name}': {rows[0]}")


# ---------- gráficos ----------

def svg_head(w, h, title, sub):
    return [f'<svg viewBox="0 0 {w} {h}" width="100%" role="img" aria-label="{html.escape(title)}" '
            f'font-family="Segoe UI, Arial" font-size="12">',
            f'<text x="0" y="20" font-size="15" font-weight="600" fill="{TEXT}">{html.escape(title)}</text>',
            f'<text x="0" y="40" fill="{SUB}">{html.escape(sub or "")}</text>']


def chart_kpis(data):
    cells = "".join(f'<div class="kpi"><div class="kpi-n">{html.escape(v)}</div>'
                    f'<div class="kpi-l">{html.escape(l)}</div></div>' for l, v in data)
    return f'<div class="kpis">{cells}</div>'


def chart_barras(g, data):
    w, bh, gap, left, y0 = 700, 26, 10, 260, 58
    h = y0 + len(data) * (bh + gap) + 6
    mx = max(v for _, v in data) or 1
    span = w - left - 70
    acc = g.get("destacar", "primera")  # primera | todas | ninguna
    s = svg_head(w, h, g["titulo"], g.get("subtitulo"))
    for k, (lab, v) in enumerate(data):
        y = y0 + k * (bh + gap)
        bw = max(2, v / mx * span)
        col_ = ACCENT if acc == "todas" or (acc == "primera" and k == 0) else MUTED
        s.append(f'<text x="{left - 10}" y="{y + bh * .68}" text-anchor="end" fill="{TEXT}">{html.escape(lab)}</text>')
        s.append(f'<rect x="{left}" y="{y}" width="{bw:.1f}" height="{bh}" fill="{col_}" rx="2"/>')
        s.append(f'<text x="{left + bw + 6}" y="{y + bh * .68}" fill="{TEXT}">{fmt(v)} {html.escape(g.get("unidad", ""))}</text>')
    return '<div class="chart">' + "".join(s) + "</svg></div>"


def chart_columnas(g, data):
    w, h, left, y0, base = 720, 360, 40, 92, 310
    band = (w - left - 20) / len(data)
    bw = band * .6
    mx = max(v for _, v in data) or 1
    sc = lambda v: v / mx * (base - y0)
    s = svg_head(w, h, g["titulo"], g.get("subtitulo"))
    nota = g.get("nota")
    if nota:
        idx = [lab for lab, _ in data].index(str(nota["antes_de"]))
        xl = left + idx * band
        s.append(f'<line x1="{xl}" x2="{xl}" y1="{y0 - 14}" y2="{base}" stroke="#999" stroke-dasharray="4 3"/>')
        s.append(f'<text x="{xl + 6}" y="{y0 - 4}" fill="{SUB}">{html.escape(nota["texto"])}</text>')
    for k, (lab, v) in enumerate(data):
        x = left + k * band + (band - bw) / 2
        hh = max(1.5, sc(v))
        col_ = ACCENT if k == len(data) - 1 else MUTED
        s.append(f'<rect x="{x:.1f}" y="{base - hh:.1f}" width="{bw:.1f}" height="{hh:.1f}" fill="{col_}"/>')
        s.append(f'<text x="{x + bw / 2:.1f}" y="{base - hh - 6:.1f}" text-anchor="middle" fill="{TEXT}">{fmt(v)}</text>')
        s.append(f'<text x="{x + bw / 2:.1f}" y="{base + 18}" text-anchor="middle" fill="{SUB}">{html.escape(lab)}</text>')
    s.append(f'<line x1="{left}" x2="{w - 20}" y1="{base}" y2="{base}" stroke="#888"/>')
    s.append(f'<text x="{left}" y="{h - 10}" fill="{SUB}">{html.escape(g.get("eje_x", ""))}</text>')
    return '<div class="chart">' + "".join(s) + "</svg></div>"


def build_chart(g, rows):
    t = g["tipo"]
    if t == "kpis":
        return chart_kpis([(r[0], r[1]) for r in rows[2:]])
    if rows:
        li, vi = col(rows, g["etiqueta"]), col(rows, g["valor"])
        data = [(r[li], num(r[vi])) for r in rows[2:] if num(r[vi]) is not None]
    else:
        data = [(l, float(v)) for l, v in g["datos"]]
    if t == "columnas":
        return chart_columnas(g, data)
    if t == "barras":
        return chart_barras(g, data)
    raise SystemExit(f"Tipo de gráfico desconocido: {t}")


# ---------- armado ----------

CSS = f"""
@page {{ size: A4; margin: 18mm 16mm; }}
body {{ font-family: 'Segoe UI', Arial, sans-serif; font-size: 10.5pt; color: {TEXT}; line-height: 1.45; }}
h1 {{ font-size: 19pt; color: {ACCENT}; margin: 0 0 4px; border-bottom: 3px solid {ACCENT}; padding-bottom: 6px; }}
h2 {{ font-size: 13.5pt; color: {ACCENT}; margin: 22px 0 8px; page-break-after: avoid; }}
h3 {{ font-size: 11.5pt; margin: 16px 0 6px; page-break-after: avoid; }}
p {{ margin: 6px 0; }}
ul, ol {{ margin: 6px 0 6px 18px; padding: 0; }}
li {{ margin: 3px 0; }}
code {{ font-family: Consolas, monospace; font-size: 9pt; background: #f1f3f5; padding: 0 3px; border-radius: 2px; }}
table {{ border-collapse: collapse; width: 100%; margin: 8px 0 12px; font-size: 9.5pt; }}
tr {{ page-break-inside: avoid; }}
th {{ background: {ACCENT}; color: #fff; padding: 5px 7px; font-weight: 600; }}
td {{ border-bottom: 1px solid #dde3ea; padding: 5px 7px; vertical-align: top; }}
tbody tr:nth-child(even) td {{ background: #f7f9fb; }}
.byline {{ color: {SUB}; margin: 2px 0 10px; }}
.kpis {{ display: flex; gap: 10px; margin: 10px 0 14px; }}
.kpi {{ flex: 1; border: 1px solid #dde3ea; border-top: 4px solid {ACCENT}; border-radius: 4px; padding: 10px; }}
.kpi-n {{ font-size: 20pt; font-weight: 700; color: {ACCENT}; }}
.kpi-l {{ color: {SUB}; font-size: 9pt; }}
.chart {{ margin: 10px 0 14px; page-break-inside: avoid; }}
"""


def browser():
    cands = [shutil.which(n) for n in ("msedge", "chrome", "google-chrome", "chromium")]
    cands += [r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
              r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
              r"C:\Program Files\Google\Chrome\Application\chrome.exe"]
    for c in cands:
        if c and pathlib.Path(c).exists():
            return c
    raise SystemExit("No encontré Edge ni Chrome para imprimir el PDF.")


def render(md, specs):
    charts = []
    for g in specs:
        if "reemplaza_tabla" in g:
            a, b, rows = find_table(md, g["reemplaza_tabla"])
            charts.append(build_chart(g, rows))
            tail = g.get("texto_despues", "")
            md = md[:a] + f"@@CHART{len(charts) - 1}@@\n" + (f"\n{tail}\n" if tail else "") + md[b:]
        elif "despues_de" in g:
            charts.append(build_chart(g, None))
            anchor = g["despues_de"] + "\n"
            if anchor not in md:
                raise SystemExit(f"No encontré el ancla '{g['despues_de']}'")
            md = md.replace(anchor, anchor + f"\n@@CHART{len(charts) - 1}@@\n", 1)
    return md, charts


def main():
    global MX_FMT
    src, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    cfg_path = src / "graficos.json"
    cfg = json.loads(cfg_path.read_text(encoding="utf-8")) if cfg_path.exists() else {}
    MX_FMT = cfg.get("formato_numeros", "mx") == "mx"
    tmp = out / ".html"
    tmp.mkdir(exist_ok=True)
    exe = browser()
    for md_file in sorted(src.glob("*.md")):
        if md_file.name.lower() == "readme.md":
            continue
        spec = cfg.get("informes", {}).get(md_file.name, {})
        md = md_file.read_text(encoding="utf-8")
        for a, b in spec.get("reemplazos", []):
            md = md.replace(a, b)
        md, charts = render(md, spec.get("graficos", []))
        body = md_to_html(md, charts)
        body = re.sub(r"<p>(\d\d/\d\d/\d{4} · [^<]+)</p>", r'<p class="byline">\1</p>', body, count=1)
        name = spec.get("pdf") or md_file.stem
        page = (f'<!doctype html><html lang="es"><head><meta charset="utf-8"><title>{html.escape(name)}</title>'
                f'<style>{CSS}</style></head><body>{body}</body></html>')
        h = tmp / f"{md_file.stem}.html"
        h.write_text(page, encoding="utf-8")
        pdf = (out / f"{name}.pdf").resolve()
        subprocess.run([exe, "--headless=new", "--disable-gpu", "--no-pdf-header-footer",
                        "--print-to-pdf-no-header", f"--print-to-pdf={pdf}", h.resolve().as_uri()],
                       check=True, capture_output=True)
        print(pdf)
    shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()
