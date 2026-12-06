# -*- coding: utf-8 -*-
"""Estudo de mapa/ambiente no estilo do projeto.

Direcao: low-poly + cel-shading, mas com clima mais sombrio e "real":
verdes fechados, nevoa fria, pedra cinza-azulada e janelas quentes como
unico ponto quente. O personagem claro precisa se ler no escuro.

Saida: docs/arte/conceitos/mapa_noite_heroi.svg
"""
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "docs" / "arte" / "conceitos"
SAIDA.mkdir(parents=True, exist_ok=True)

OUT = "#120f16"
CREME = "#f4ead8"
CREME_ESCURO = "#c9bba6"
QUENTE = "#ffb35c"
QUENTE_CLARO = "#ffd89a"
FRIO = "#cfe2f2"


def pts(v):
    return " ".join(f"{x},{y}" for x, y in v)


def poly(v, fill, opacity=1.0, stroke=None, sw=2.0):
    a = f'fill="{fill}"'
    if opacity < 1.0:
        a += f' opacity="{opacity}"'
    if stroke:
        a += f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"'
    return f'<polygon points="{pts(v)}" {a}/>'


def rect(x, y, w, h, fill, opacity=1.0, rx=0, stroke=None, sw=2.0):
    a = f'x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" opacity="{opacity}"'
    if rx:
        a += f' rx="{rx}"'
    if stroke:
        a += f' stroke="{stroke}" stroke-width="{sw}"'
    return f'<rect {a}/>'


def line(x1, y1, x2, y2, color, width=3.0, opacity=1.0):
    return (f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" '
            f'stroke-width="{width}" stroke-linecap="round" opacity="{opacity}"/>')


def pinheiro(x, base, altura, largura, tons, stroke=True):
    """Pinheiro low-poly: tronco + tres triangulos facetados."""
    b = []
    tronco_w = max(6, largura * 0.12)
    b.append(poly([(x - tronco_w / 2, base - altura * 0.18), (x + tronco_w / 2, base - altura * 0.18),
                   (x + tronco_w / 2, base), (x - tronco_w / 2, base)],
                  tons[3], stroke=OUT if stroke else None, sw=2.2))
    camadas = [
        (base - altura * 0.12, altura * 0.46, largura * 0.62),
        (base - altura * 0.38, altura * 0.48, largura * 0.82),
        (base - altura * 0.66, altura * 0.50, largura),
    ]
    for i, (cy, h, w) in enumerate(camadas):
        topo = cy - h
        b.append(poly([(x, topo), (x + w / 2, cy), (x + w * 0.12, cy - h * 0.10),
                       (x, cy - h * 0.02), (x - w * 0.12, cy - h * 0.10), (x - w / 2, cy)],
                      tons[0], stroke=OUT if stroke else None, sw=2.2))
        b.append(poly([(x, topo), (x - w * 0.12, cy - h * 0.10), (x - w / 2, cy),
                       (x - w * 0.18, cy - h * 0.04)], tons[1]))
        b.append(poly([(x, topo), (x + w * 0.12, cy - h * 0.10), (x + w / 2, cy),
                       (x + w * 0.18, cy - h * 0.04)], tons[2]))
    return "".join(b)


def casa(x, y, w, h, telhado, janelas, porta=True):
    """Casa de pedra com telhado facetado e janelas quentes."""
    b = []
    # Corpo de pedra
    b.append(poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)],
                  "#4b5664", stroke=OUT, sw=3.2))
    b.append(poly([(x, y), (x + w * 0.38, y), (x + w * 0.38, y + h), (x, y + h)],
                  "#3b4552"))
    b.append(poly([(x + w * 0.38, y), (x + w * 0.72, y), (x + w * 0.72, y + h), (x + w * 0.38, y + h)],
                  "#586576"))
    b.append(poly([(x + w * 0.72, y), (x + w, y), (x + w, y + h), (x + w * 0.72, y + h)],
                  "#46505e"))
    # Faixa de pedra e beiral
    b.append(rect(x - 4, y + h - 10, w + 8, 10, "#2f3742", 0.95, stroke=OUT, sw=2.0))
    # Telhado
    b.append(poly([(x - 16, y), (x + w / 2, y - telhado), (x + w + 16, y)],
                  "#232a33", stroke=OUT, sw=3.2))
    b.append(poly([(x - 16, y), (x + w / 2, y - telhado), (x + w * 0.34, y),
                   (x + w * 0.12, y - telhado * 0.30)], "#2e3743"))
    b.append(poly([(x + w / 2, y - telhado), (x + w + 16, y), (x + w * 0.80, y),
                   (x + w * 0.62, y - telhado * 0.34)], "#1b2129"))
    b.append(poly([(x + w * 0.44, y - telhado * 0.62), (x + w * 0.56, y - telhado * 0.62),
                   (x + w * 0.50, y - telhado * 0.96)], "#5b6778", 0.35))
    # Janelas quentes (o unico ponto quente)
    for (jx, jy, jw, jh) in janelas:
        b.append(rect(jx - 4, jy - 4, jw + 8, jh + 8, QUENTE, 0.35, rx=3))
        b.append('<rect x="%s" y="%s" width="%s" height="%s" rx="2" fill="%s" filter="url(#brilho)" opacity="0.75"/>'
                 % (jx, jy, jw, jh, QUENTE))
        b.append(rect(jx, jy, jw, jh, QUENTE_CLARO, 0.95, rx=2, stroke=OUT, sw=2.0))
        b.append(rect(jx, jy, jw, jh * 0.42, "#fff0c8", 0.55, rx=2))
        b.append(line(jx + jw / 2, jy, jx + jw / 2, jy + jh, "#3a2a1c", 2.0, 0.9))
        b.append(line(jx, jy + jh / 2, jx + jw, jy + jh / 2, "#3a2a1c", 2.0, 0.9))
    # Porta
    if porta:
        px = x + w * 0.44
        pw = w * 0.16
        b.append(rect(px, y + h - 42, pw, 42, "#2a211a", 0.98, rx=2, stroke=OUT, sw=2.2))
        b.append(rect(px + 2, y + h - 40, pw - 4, 38, "#3d2f24", 0.95, rx=2))
        b.append('<circle cx="%s" cy="%s" r="2" fill="%s" opacity="0.8"/>'
                 % (px + pw - 5, y + h - 20, QUENTE))
    return "".join(b)


def torre(x, y, w, h, janelas):
    b = []
    b.append(poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)],
                  "#4a5563", stroke=OUT, sw=3.4))
    b.append(poly([(x, y), (x + w * 0.34, y), (x + w * 0.34, y + h), (x, y + h)], "#39434f"))
    b.append(poly([(x + w * 0.34, y), (x + w * 0.68, y), (x + w * 0.68, y + h), (x + w * 0.34, y + h)], "#5b6879"))
    b.append(poly([(x + w * 0.68, y), (x + w, y), (x + w, y + h), (x + w * 0.68, y + h)], "#46505e"))
    # Ameias
    b.append(rect(x - 6, y - 14, w + 12, 14, "#2f3742", 1.0, stroke=OUT, sw=2.4))
    for i in range(4):
        b.append(rect(x - 6 + i * (w + 12) / 4 + 3, y - 26, (w + 12) / 4 - 8, 16, "#2f3742", 1.0,
                      stroke=OUT, sw=2.2))
    # Telhado conico
    b.append(poly([(x - 10, y - 26), (x + w / 2, y - 96), (x + w + 10, y - 26)],
                  "#20262f", stroke=OUT, sw=3.2))
    b.append(poly([(x - 10, y - 26), (x + w / 2, y - 96), (x + w * 0.42, y - 26)],
                  "#2b323d"))
    b.append(poly([(x + w / 2, y - 96), (x + w + 10, y - 26), (x + w * 0.70, y - 26)],
                  "#171c23"))
    b.append(line(x + w / 2, y - 96, x + w / 2, y - 114, "#5b6778", 3.0, 0.8))
    # Janelas
    for (jx, jy, jw, jh) in janelas:
        b.append(rect(jx - 5, jy - 5, jw + 10, jh + 10, QUENTE, 0.30, rx=3))
        b.append('<rect x="%s" y="%s" width="%s" height="%s" rx="3" fill="%s" filter="url(#brilho)" opacity="0.8"/>'
                 % (jx, jy, jw, jh, QUENTE))
        b.append(rect(jx, jy, jw, jh, QUENTE_CLARO, 0.95, rx=3, stroke=OUT, sw=2.2))
        b.append(rect(jx, jy, jw, jh * 0.4, "#fff0c8", 0.55, rx=3))
        b.append(line(jx + jw / 2, jy, jx + jw / 2, jy + jh, "#3a2a1c", 2.2, 0.9))
    return "".join(b)


def heroi(x, base):
    """Heroi claro, low-poly, com luz fria de borda."""
    b = []
    # Sombra no chao
    b.append('<ellipse cx="%s" cy="%s" rx="66" ry="13" fill="#05080a" opacity="0.6"/>'
             % (x, base + 4))
    # Capa / manto creme (massa clara que le no escuro)
    b.append(poly([(x - 40, base - 170), (x - 14, base - 190), (x + 20, base - 188),
                   (x + 42, base - 160), (x + 34, base - 70), (x + 28, base - 6),
                   (x - 34, base - 6), (x - 44, base - 66)],
                  CREME, stroke=OUT, sw=3.4))
    b.append(poly([(x - 44, base - 66), (x - 34, base - 6), (x - 8, base - 6),
                   (x - 16, base - 112), (x - 40, base - 170)], CREME_ESCURO))
    b.append(poly([(x + 20, base - 188), (x + 42, base - 160), (x + 34, base - 70),
                   (x + 28, base - 6), (x + 10, base - 6), (x + 18, base - 118)],
                  "#e2d7c5", 0.85))
    # Dobras da capa
    b.append(line(x - 26, base - 150, x - 20, base - 14, "#9e917f", 3.0, 0.55))
    b.append(line(x + 12, base - 176, x + 6, base - 12, "#9e917f", 2.4, 0.40))
    b.append(poly([(x - 18, base - 186), (x + 2, base - 190), (x - 4, base - 160),
                   (x - 22, base - 150)], CREME, 0.9))
    # Pernas
    b.append(poly([(x - 24, base - 96), (x - 2, base - 96), (x - 6, base - 8), (x - 30, base - 8)],
                  "#2f3a48", stroke=OUT, sw=2.8))
    b.append(poly([(x + 2, base - 96), (x + 24, base - 96), (x + 30, base - 8), (x + 6, base - 8)],
                  "#3d4a5a", stroke=OUT, sw=2.8))
    # Botas
    b.append(poly([(x - 34, base - 10), (x - 4, base - 10), (x - 2, base), (x - 40, base)],
                  "#1d242e", stroke=OUT, sw=2.6))
    b.append(poly([(x + 2, base - 10), (x + 32, base - 10), (x + 40, base), (x + 4, base)],
                  "#252e39", stroke=OUT, sw=2.6))
    # Tunica clara
    b.append(poly([(x - 30, base - 164), (x + 30, base - 164), (x + 36, base - 78),
                   (x + 4, base - 70), (x - 36, base - 80)],
                  "#cfdae7", stroke=OUT, sw=3.0))
    b.append(poly([(x - 30, base - 164), (x - 4, base - 164), (x - 8, base - 72),
                   (x - 36, base - 80)], "#9fb2c6"))
    b.append(poly([(x - 4, base - 164), (x + 30, base - 164), (x + 36, base - 78),
                   (x + 4, base - 70)], "#e6eef7", 0.8))
    # Cinto
    b.append(rect(x - 34, base - 96, 70, 10, "#6b5436", 0.98, stroke=OUT, sw=2.0))
    b.append(rect(x - 6, base - 98, 12, 14, "#ffd23f", 0.95, rx=2, stroke=OUT, sw=2.0))
    # Espada (lamina atras do braco esquerdo)
    b.append(poly([(x - 58, base - 186), (x - 51, base - 190), (x - 46, base - 92),
                   (x - 53, base - 88)], "#b9c8d8", stroke=OUT, sw=2.2))
    b.append(poly([(x - 58, base - 186), (x - 55, base - 187), (x - 50, base - 90),
                   (x - 53, base - 89)], "#eef4fa", 0.85))
    b.append(poly([(x - 64, base - 96), (x - 40, base - 96), (x - 42, base - 88),
                   (x - 62, base - 88)], "#c8a05a", stroke=OUT, sw=2.0))
    b.append(rect(x - 57, base - 88, 8, 15, "#6b4a2a", 1.0, rx=2, stroke=OUT, sw=2.0))
    # Braco esquerdo
    b.append(poly([(x - 30, base - 160), (x - 52, base - 150), (x - 56, base - 100),
                   (x - 40, base - 96), (x - 30, base - 136)],
                  "#b9c8d8", stroke=OUT, sw=2.8))
    b.append(poly([(x - 40, base - 96), (x - 56, base - 100), (x - 60, base - 78),
                   (x - 44, base - 74)], "#e8c39e", stroke=OUT, sw=2.6))
    # Braco direito
    b.append(poly([(x + 30, base - 158), (x + 50, base - 146), (x + 54, base - 98),
                   (x + 38, base - 94), (x + 28, base - 134)],
                  "#dce6f0", stroke=OUT, sw=2.8))
    b.append(poly([(x + 38, base - 94), (x + 54, base - 98), (x + 58, base - 76),
                   (x + 42, base - 72)], "#f0cfa8", stroke=OUT, sw=2.6))
    # Capuz (atras da cabeca)
    b.append(poly([(x - 22, base - 184), (x - 14, base - 208), (x + 6, base - 216),
                   (x + 26, base - 206), (x + 32, base - 188), (x + 28, base - 168),
                   (x + 18, base - 158), (x - 10, base - 162), (x - 24, base - 176)],
                  CREME_ESCURO, stroke=OUT, sw=3.0))
    # Rosto
    b.append(poly([(x + 2, base - 204), (x + 16, base - 199), (x + 22, base - 186),
                   (x + 18, base - 172), (x + 6, base - 166), (x - 6, base - 174),
                   (x - 8, base - 190), (x - 4, base - 200)],
                  "#f0cfa8", stroke=OUT, sw=2.4))
    b.append(poly([(x + 12, base - 198), (x + 22, base - 186), (x + 18, base - 172),
                   (x + 6, base - 166), (x + 12, base - 182)], "#c09a76", 0.55))
    # Olhos e boca
    b.append(rect(x + 1, base - 188, 4, 4, "#241a20", 0.95, rx=1))
    b.append(rect(x + 12, base - 188, 4, 4, "#241a20", 0.95, rx=1))
    b.append('<circle cx="' + str(x + 2) + '" cy="' + str(base - 187) + '" r="1" fill="' + CREME + '"/>')
    b.append(line(x + 6, base - 176, x + 12, base - 176, "#6e3f2a", 1.8, 0.9))
    b.append(poly([(x + 7, base - 182), (x + 11, base - 182), (x + 10, base - 178)],
                  "#c09a76", 0.8))
    # Abertura do capuz (aro claro em volta do rosto)
    b.append(poly([(x - 16, base - 196), (x - 4, base - 208), (x + 14, base - 204),
                   (x + 10, base - 197), (x - 4, base - 200), (x - 12, base - 190)],
                  CREME, stroke=OUT, sw=2.4))
    b.append(poly([(x - 18, base - 180), (x - 10, base - 162), (x + 18, base - 158),
                   (x + 12, base - 166), (x - 6, base - 168)], CREME, 0.55))
    # Luz fria de borda
    b.append(line(x - 40, base - 170, x - 44, base - 66, FRIO, 3.0, 0.65))
    b.append(line(x - 44, base - 66, x - 34, base - 8, FRIO, 2.4, 0.4))
    b.append(line(x - 14, base - 208, x - 18, base - 180, FRIO, 2.4, 0.55))
    b.append(line(x - 58, base - 186, x - 54, base - 96, FRIO, 1.6, 0.55))
    # Rim quente discreto do lado das janelas
    b.append(line(x + 28, base - 6, x + 38, base - 70, QUENTE, 2.0, 0.25))
    b.append(line(x + 26, base - 206, x + 32, base - 188, QUENTE, 1.8, 0.18))
    return "".join(b)


def mapa():
    b = []
    # Ceu
    b.append('<rect x="0" y="0" width="1200" height="675" fill="url(#ceu)"/>')
    # Estrelas frias
    for (sx, sy, r, o) in [(120, 70, 1.4, .5), (240, 120, 1.0, .35), (460, 60, 1.2, .4),
                           (610, 100, 1.0, .3), (760, 50, 1.3, .45), (1040, 80, 1.1, .35),
                           (1110, 160, 1.0, .25), (340, 170, 1.0, .28), (900, 60, 1.5, .5)]:
        b.append(f'<circle cx="{sx}" cy="{sy}" r="{r}" fill="#cfe2f2" opacity="{o}"/>')
    # Lua fria
    b.append('<circle cx="900" cy="112" r="86" fill="#bcd2e2" opacity="0.10" filter="url(#nevoa_larga)"/>')
    b.append('<circle cx="900" cy="112" r="38" fill="#d7e3ec" opacity="0.42" filter="url(#nevoa)"/>')
    b.append('<circle cx="888" cy="104" r="4" fill="#8fa3b3" opacity="0.25"/>')
    b.append('<circle cx="910" cy="124" r="6" fill="#8fa3b3" opacity="0.20"/>')
    # Montanhas distantes
    b.append(poly([(0, 312), (120, 252), (250, 292), (392, 232), (520, 282),
                   (668, 238), (820, 300), (960, 246), (1090, 292), (1200, 258),
                   (1200, 430), (0, 430)], "#1a2923"))
    b.append(poly([(0, 312), (120, 252), (244, 292), (120, 320), (0, 336)], "#22342c"))
    b.append(poly([(392, 232), (520, 282), (402, 310), (330, 286)], "#22342c"))
    b.append(poly([(668, 238), (820, 300), (700, 326), (610, 290)], "#1f3028"))
    b.append(poly([(960, 246), (1090, 292), (980, 318), (900, 292)], "#22342c"))
    b.append(poly([(520, 282), (668, 238), (700, 326), (560, 324)], "#17241f"))
    # Nevoa no horizonte
    b.append('<ellipse cx="600" cy="336" rx="760" ry="76" fill="#9fb2bf" opacity="0.13" filter="url(#nevoa_larga)"/>')
    b.append('<ellipse cx="260" cy="366" rx="420" ry="54" fill="#aebfca" opacity="0.10" filter="url(#nevoa_larga)"/>')
    b.append('<ellipse cx="980" cy="360" rx="380" ry="50" fill="#aebfca" opacity="0.10" filter="url(#nevoa_larga)"/>')
    # Floresta distante
    for (fx, fb, fh, fw) in [(30, 420, 120, 54), (96, 424, 150, 64), (170, 420, 110, 48),
                             (1010, 420, 130, 58), (1090, 424, 160, 70), (1160, 420, 120, 52)]:
        b.append(pinheiro(fx, fb, fh, fw, ["#16241d", "#1d3025", "#101a15", "#0d1511"], False))
    # Chao
    b.append(poly([(0, 420), (1200, 420), (1200, 675), (0, 675)], "#141d18"))
    b.append(poly([(0, 470), (1200, 470), (1200, 675), (0, 675)], "#111814"))
    # Caminho de pedra
    b.append(poly([(460, 440), (660, 440), (880, 675), (330, 675)], "#232d29"))
    b.append(poly([(470, 448), (590, 448), (640, 675), (410, 675)], "#2b3731"))
    b.append(poly([(610, 448), (660, 440), (880, 675), (760, 675)], "#1c2521"))
    for (px, py, pw, ph) in [(500, 500, 90, 22), (590, 540, 120, 26), (470, 590, 150, 30),
                             (640, 620, 170, 34), (520, 650, 190, 30)]:
        b.append(poly([(px, py), (px + pw, py - 6), (px + pw + 12, py + ph), (px - 10, py + ph + 4)],
                      "#2f3b35", 0.75, stroke=OUT, sw=1.4))
    # Poca reflexo frio
    b.append('<ellipse cx="700" cy="600" rx="96" ry="18" fill="#2b4a4d" opacity="0.35" filter="url(#nevoa)"/>')
    b.append('<ellipse cx="700" cy="598" rx="60" ry="8" fill="#6f8f93" opacity="0.16"/>')
    # Casas
    b.append(casa(680, 392, 150, 112, 74,
                  [(714, 432, 22, 30), (776, 432, 22, 30)], True))
    b.append(casa(548, 414, 104, 88, 56, [(574, 448, 18, 24)], True))
    b.append(casa(852, 424, 140, 104, 66, [(892, 458, 20, 26), (944, 458, 20, 26)], False))
    # Torre
    b.append(torre(760, 300, 76, 206, [(782, 352, 16, 26), (782, 412, 16, 26)]))
    # Muro baixo ligando as casas
    b.append(poly([(560, 486), (700, 486), (700, 502), (560, 502)], "#3a4450", 0.95, stroke=OUT, sw=2.2))
    b.append(poly([(560, 486), (700, 486), (700, 492), (560, 492)], "#4d5866"))
    # Primeiro plano: pinheiros e rochas emoldurando
    for (fx, fb, fh, fw) in [(40, 690, 320, 190), (150, 695, 250, 150), (1120, 692, 330, 200),
                             (1040, 700, 240, 150)]:
        b.append(pinheiro(fx, fb, fh, fw, ["#0b1310", "#101c16", "#070d0a", "#0a100c"]))
    b.append(poly([(0, 610), (140, 590), (190, 675), (0, 675)], "#0c1210"))
    b.append(poly([(1200, 600), (1060, 586), (1010, 675), (1200, 675)], "#0c1210"))
    b.append(poly([(870, 640), (930, 622), (980, 675), (860, 675)], "#1c2521", 0.9))
    b.append(poly([(250, 640), (300, 628), (330, 675), (230, 675)], "#1c2521", 0.9))
    # Heroi claro em primeiro plano
    b.append(heroi(402, 612))
    # Neblina na frente das pernas
    b.append('<ellipse cx="430" cy="620" rx="260" ry="34" fill="#b9c8d2" opacity="0.10" filter="url(#nevoa_larga)"/>')
    # Vinheta
    b.append('<rect x="0" y="0" width="1200" height="675" fill="url(#vinheta)"/>')
    return "".join(b)


def documento():
    defs = """
    <defs>
      <linearGradient id="ceu" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#070a0e"/>
        <stop offset="0.45" stop-color="#101a17"/>
        <stop offset="0.72" stop-color="#1b2a23"/>
        <stop offset="1" stop-color="#0a100d"/>
      </linearGradient>
      <filter id="nevoa" x="-50%" y="-50%" width="200%" height="200%">
        <feGaussianBlur stdDeviation="10"/>
      </filter>
      <filter id="nevoa_larga" x="-50%" y="-50%" width="200%" height="200%">
        <feGaussianBlur stdDeviation="28"/>
      </filter>
      <filter id="brilho" x="-120%" y="-120%" width="340%" height="340%">
        <feGaussianBlur stdDeviation="9"/>
      </filter>
      <radialGradient id="vinheta" cx="0.5" cy="0.42" r="0.78">
        <stop offset="0.52" stop-color="#000000" stop-opacity="0"/>
        <stop offset="1" stop-color="#030507" stop-opacity="0.82"/>
      </radialGradient>
    </defs>
    """
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 675" '
            'width="1200" height="675">' + defs + mapa() + "</svg>")


if __name__ == "__main__":
    destino = SAIDA / "mapa_noite_heroi.svg"
    destino.write_text(documento(), encoding="utf-8")
    print("gerado:", destino.relative_to(RAIZ))
