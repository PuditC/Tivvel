"""Extract concepts + SVGs from model answers and build a comparison sheet.

usage: python3 -I sheet.py <out_dir> <source_label>=<answer.md> [...]
writes <out_dir>/svg/<label>-<n>-{idle,input,menu}.svg and <out_dir>/sheet.html
"""
import html
import os
import re
import sys

KINDS = ["idle", "input", "menu"]


def parse(md):
    parts = re.split(r"^##\s*Concept\s*(\d+)\s*[:：]\s*(.+)$", md, flags=re.M)
    out = []
    for i in range(1, len(parts) - 2, 3):
        num, name, body = parts[i], parts[i + 1].strip(), parts[i + 2]
        # take the <svg> elements themselves: models don't always put the ``` fence on its own line
        svgs = re.findall(r"<svg\b.*?</svg>", body, flags=re.S)
        # "- ไอเดีย...: text" (GPT) or "### ไอเดีย...\ntext" (Gemini)
        idea = re.search(r"ไอเดีย[^\n:：]*(?:[:：][ \t]*|\n+)([^\n#].+)", body)
        risk = re.search(r"ความเสี่ยง[^\n]*?[:：]\s*(.+)", body)
        level = re.search(r"ระดับ[^\n:：]*[:：][\s*]*([AB])\b", body)
        if level:
            name = f"[{level.group(1)}] {name}"
        out.append({
            "num": num, "name": name, "svgs": svgs[:3],
            "idea": idea.group(1).strip() if idea else "",
            "risk": risk.group(1).strip() if risk else "",
        })
    return out


def main():
    out_dir = sys.argv[1]
    svg_dir = os.path.join(out_dir, "svg")
    os.makedirs(svg_dir, exist_ok=True)
    rows = []
    for arg in sys.argv[2:]:
        label, path = arg.split("=", 1)
        concepts = parse(open(path, encoding="utf-8").read())
        print(f"{label}: {len(concepts)} concepts")
        for c in concepts:
            files = []
            for kind, svg in zip(KINDS, c["svgs"]):
                fn = f"{label}-{c['num']}-{kind}.svg"
                with open(os.path.join(svg_dir, fn), "w", encoding="utf-8") as f:
                    f.write(svg.strip())
                files.append((kind, fn))
            print(f"  {c['num']}. {c['name']} -> {len(files)} svg")
            rows.append((label, c, files))

    def img(fn, px, bg):
        return (f'<div class="cell" style="background:{bg}">'
                f'<img src="svg/{fn}" width="{px}" height="{px}"></div>')

    h = ['<!doctype html><meta charset="utf-8"><style>',
         'body{font:13px -apple-system,sans-serif;margin:16px;background:#fff;width:1150px}',
         '.row{display:flex;align-items:center;gap:10px;border-bottom:1px solid #ddd;padding:10px 0}',
         '.meta{width:230px}.meta b{font-size:15px}.meta small{color:#666;display:block}',
         '.cell{display:flex;align-items:center;justify-content:center;padding:4px;border-radius:6px}',
         '.grp{display:flex;align-items:center;gap:6px}.sep{width:1px;height:110px;background:#ccc}',
         '</style>']
    for label, c, files in rows:
        f = dict(files)
        cells = []
        if "idle" in f:
            cells.append('<div class="grp">' + img(f["idle"], 128, "#f4f4f4")
                         + "".join(img(f["idle"], p, "#f4f4f4") for p in (40, 32, 16))
                         + img(f["idle"], 40, "#1e1e1e") + "</div>")
        if "input" in f:
            cells.append('<div class="sep"></div><div class="grp">' + img(f["input"], 128, "#f4f4f4")
                         + img(f["input"], 40, "#f4f4f4") + "</div>")
        if "menu" in f:
            cells.append('<div class="sep"></div><div class="grp">'
                         + img(f["menu"], 22, "#ececec") + img(f["menu"], 16, "#ececec")
                         + f'<div class="cell" style="background:#2a2a2a"><img src="svg/{f["menu"]}" '
                         f'width="22" height="22" style="filter:invert(1)"></div></div>')
        h.append(f'<div class="row"><div class="meta"><b>{html.escape(label)}-{c["num"]} '
                 f'{html.escape(c["name"])}</b><small>{html.escape(c["idea"][:110])}</small></div>'
                 + "".join(cells) + "</div>")
    with open(os.path.join(out_dir, "sheet.html"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(h))
    print("sheet:", os.path.join(out_dir, "sheet.html"))


if __name__ == "__main__":
    main()
