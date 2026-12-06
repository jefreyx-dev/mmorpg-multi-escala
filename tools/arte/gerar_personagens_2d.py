# -*- coding: utf-8 -*-
"""Gera retratos 2D de personagem (bustos) no estilo cel + low-poly.

Saida: docs/arte/conceitos/retrato_<raca>.svg
"""
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "docs" / "arte" / "conceitos"
SAIDA.mkdir(parents=True, exist_ok=True)

OUT = "#1a1020"
CREME = "#ffe9c4"
QUENTE = "#ffb35c"


def _rgb(hexcor):
    hexcor = hexcor.lstrip("#")
    return tuple(int(hexcor[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    """Interpola duas cores hex (t=0 -> a, t=1 -> b)."""
    ra, ga, ba = _rgb(a)
    rb, gb, bb = _rgb(b)
    return "#%02x%02x%02x" % (
        round(ra + (rb - ra) * t),
        round(ga + (gb - ga) * t),
        round(ba + (bb - ba) * t),
    )



def pts(v):
    return " ".join(f"{x},{y}" for x, y in v)


def poly(v, fill, opacity=1.0, stroke=None, sw=5.0):
    a = f'fill="{fill}"'
    if opacity < 1.0:
        a += f' opacity="{opacity}"'
    if stroke:
        a += f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"'
    return f'<polygon points="{pts(v)}" {a}/>'


def line(x1, y1, x2, y2, color, width=4.0, opacity=1.0):
    return (f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{color}" '
            f'stroke-width="{width}" stroke-linecap="round" opacity="{opacity}"/>')


def path(d, fill="none", stroke=None, sw=5.0, opacity=1.0):
    a = f'fill="{fill}" opacity="{opacity}"'
    if stroke:
        a += f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"'
    return f'<path d="{d}" {a}/>'


def retrato(cfg):
    pele = cfg["pele"]
    cabelo = cfg["cabelo"]
    roupa = cfg["roupa"]
    acento = cfg["acento"]
    orelha = cfg["orelha"]
    estilo = cfg["estilo"]

    b = []
    # Fundo e halo facetado
    b.append('<rect x="0" y="0" width="320" height="360" rx="26" fill="#0f141b"/>')
    b.append(poly([(160, 26), (232, 58), (272, 138), (250, 244), (160, 306),
                   (70, 244), (48, 138), (88, 58)], acento, 0.07))
    b.append(poly([(160, 26), (232, 58), (206, 140), (160, 120), (114, 140), (88, 58)],
                  acento, 0.05))
    b.append(poly([(160, 306), (250, 244), (210, 250), (160, 288), (110, 250), (70, 244)],
                  "#000000", 0.18))
    b.append('<rect x="3" y="3" width="314" height="354" rx="24" fill="none" stroke="#263141" stroke-width="2"/>')
    b.append('<rect x="14" y="14" width="292" height="332" rx="18" fill="none" stroke="' + acento + '" stroke-width="1.2" opacity="0.35"/>')

    # Ombros / torso
    b.append(poly([(144, 204), (176, 204), (182, 244), (138, 244)],
                  mix(pele["base"], "#1a1020", 0.38), stroke=OUT, sw=4))
    b.append(poly([(148, 208), (160, 212), (160, 244), (138, 244)],
                  mix(pele["base"], "#1a1020", 0.58), 0.9))
    b.append(poly([(58, 360), (68, 292), (104, 252), (160, 240), (216, 252),
                   (252, 292), (262, 360)], roupa["base"], stroke=OUT, sw=5))
    b.append(poly([(58, 360), (68, 292), (104, 252), (126, 246), (112, 300), (98, 360)],
                  roupa["escuro"]))
    b.append(poly([(212, 250), (252, 292), (262, 360), (236, 360), (224, 300)],
                  roupa["claro"], 0.55))
    b.append(poly([(130, 246), (160, 240), (190, 246), (176, 302), (144, 302)],
                  roupa["claro"], 0.22))
    # Gola
    b.append(poly([(104, 252), (132, 246), (146, 262), (118, 276)], roupa["escuro"], stroke=OUT, sw=3.4))
    b.append(poly([(216, 252), (188, 246), (174, 262), (202, 276)], roupa["base"], stroke=OUT, sw=3.4))
    b.append(poly([(150, 246), (170, 246), (166, 266), (154, 266)], acento, 0.9, stroke=OUT, sw=2.4))
    # Luz de borda fria no ombro esquerdo
    b.append(path("M72,300 Q82,268 108,252", stroke=CREME, sw=3.4, opacity=0.55))
    b.append(path("M244,286 Q240,318 236,346", stroke=QUENTE, sw=2.4, opacity=0.35))

    # Cabelo de trás (antes do rosto)
    if estilo == "longo":
        b.append(poly([(102, 80), (124, 58), (160, 50), (200, 58), (222, 84),
                       (232, 160), (214, 232), (186, 250), (190, 178), (184, 110),
                       (160, 96), (136, 110), (130, 178), (134, 250), (106, 232),
                       (88, 160)], cabelo["escuro"], stroke=OUT, sw=5))
        b.append(poly([(222, 84), (232, 160), (214, 232), (196, 236), (206, 160), (214, 104)],
                      cabelo["base"]))
        b.append(poly([(102, 80), (88, 160), (106, 232), (122, 236), (114, 160), (108, 104)],
                      cabelo["base"]))
    if estilo == "moicano":
        b.append(poly([(132, 92), (150, 46), (166, 40), (178, 92), (170, 130), (150, 120)],
                      cabelo["base"], stroke=OUT, sw=4.5))
        b.append(poly([(150, 46), (166, 40), (160, 92), (148, 86)], cabelo["claro"]))
        b.append(poly([(104, 96), (120, 70), (140, 96), (128, 112)], cabelo["escuro"], 0.9))
        b.append(poly([(216, 96), (200, 70), (180, 96), (192, 112)], cabelo["escuro"], 0.9))

    # Cabeça
    cabeca = [(160, 50), (198, 58), (220, 84), (226, 124), (216, 164), (194, 192),
              (160, 204), (126, 192), (104, 164), (94, 124), (100, 84), (122, 58)]
    b.append(poly(cabeca, pele["base"], stroke=OUT, sw=5.5))
    # Plano frontal iluminado
    b.append(poly([(160, 62), (190, 70), (204, 94), (208, 126), (196, 160),
                   (160, 184), (124, 160), (112, 126), (116, 94), (130, 70)],
                  pele["claro"], 0.55))
    # Sombra do lado direito (luz vem da esquerda), colada na borda
    b.append(poly([(198, 76), (220, 84), (226, 124), (216, 164), (194, 192),
                   (160, 204), (172, 196), (188, 178), (198, 148), (200, 108)],
                  pele["escuro"], 0.72))
    b.append(poly([(216, 164), (194, 192), (160, 204), (176, 198), (198, 184), (214, 162)],
                  pele["fundo"], 0.55))
    # Brilho de testa
    b.append(poly([(130, 72), (160, 63), (190, 71), (184, 90), (160, 86), (136, 90)],
                  CREME, 0.22))
    # Bochecha / queixo
    b.append(poly([(116, 138), (128, 166), (160, 186), (160, 204), (126, 192),
                   (104, 164)], pele["claro"], 0.25))
    b.append(poly([(138, 184), (160, 192), (182, 184), (176, 198), (160, 204), (144, 198)],
                  pele["escuro"], 0.8))

    # Orelhas
    if orelha == "elfo":
        b.append(poly([(104, 118), (74, 92), (92, 128), (98, 152)], pele["base"], stroke=OUT, sw=4))
        b.append(poly([(100, 128), (84, 110), (94, 138), (98, 148)], pele["escuro"]))
        b.append(poly([(216, 118), (246, 92), (228, 128), (222, 152)], pele["base"], stroke=OUT, sw=4))
        b.append(poly([(220, 128), (236, 110), (226, 138), (222, 148)], pele["escuro"]))
    elif orelha == "orc":
        b.append(poly([(104, 116), (82, 104), (102, 136), (110, 152)], pele["base"], stroke=OUT, sw=4))
        b.append(poly([(216, 116), (238, 104), (218, 136), (210, 152)], pele["base"], stroke=OUT, sw=4))
        b.append('<circle cx="82" cy="142" r="5" fill="' + QUENTE + '" stroke="' + OUT + '" stroke-width="2.4"/>')
    elif orelha == "anao":
        b.append(poly([(102, 122), (88, 114), (92, 146), (106, 156)], pele["base"], stroke=OUT, sw=4))
        b.append(poly([(218, 122), (232, 114), (228, 146), (214, 156)], pele["base"], stroke=OUT, sw=4))
    else:
        b.append(poly([(102, 122), (94, 116), (96, 144), (106, 152)], pele["base"], stroke=OUT, sw=4))
        b.append(poly([(218, 122), (226, 116), (224, 144), (214, 152)], pele["base"], stroke=OUT, sw=4))

    # Cabelo da frente
    if estilo == "curto":
        b.append(poly([(100, 86), (122, 58), (160, 50), (198, 58), (220, 86),
                       (212, 78), (192, 64), (160, 58), (128, 64), (108, 78)],
                      cabelo["base"], stroke=OUT, sw=4.5))
        b.append(poly([(122, 58), (160, 50), (184, 62), (160, 66), (136, 64)], cabelo["claro"]))
        b.append(poly([(100, 86), (108, 78), (128, 64), (148, 62), (124, 82), (110, 100)],
                      cabelo["escuro"]))
    elif estilo == "longo":
        b.append(poly([(100, 86), (122, 58), (160, 50), (198, 58), (220, 86),
                       (214, 100), (204, 74), (160, 62), (116, 74), (106, 100)],
                      cabelo["base"], stroke=OUT, sw=4.5))
        b.append(poly([(122, 58), (160, 50), (196, 60), (186, 70), (160, 66), (134, 68)],
                      cabelo["claro"]))
        b.append(poly([(106, 100), (116, 74), (132, 68), (120, 96), (114, 128), (104, 124)],
                      cabelo["escuro"]))
        b.append(poly([(214, 100), (204, 74), (188, 68), (200, 96), (206, 128), (216, 124)],
                      cabelo["escuro"]))
        # Mechas laterais longas
        b.append(poly([(96, 110), (108, 104), (112, 190), (102, 226), (92, 186)], cabelo["base"], stroke=OUT, sw=4))
        b.append(poly([(224, 110), (212, 104), (208, 190), (218, 226), (228, 186)], cabelo["base"], stroke=OUT, sw=4))
    elif estilo == "anao":
        # Topo careca com elmo facetado
        b.append(poly([(104, 88), (122, 60), (160, 52), (198, 60), (216, 88),
                       (204, 78), (180, 66), (160, 62), (140, 66), (116, 78)],
                      "#5f6b7a", stroke=OUT, sw=4.5))
        b.append(poly([(122, 60), (160, 52), (198, 60), (190, 72), (160, 66), (130, 72)],
                      "#8a98a8"))
        b.append(poly([(160, 52), (198, 60), (216, 88), (206, 86), (190, 70)], "#39424f"))
        b.append(poly([(140, 66), (160, 62), (160, 66), (146, 74)], CREME, 0.35))

    # Sobrancelhas
    b.append(poly([(122, 108), (150, 102), (150, 110), (126, 116)], cabelo["escuro"], stroke=OUT, sw=2.4))
    b.append(poly([(170, 102), (198, 108), (194, 116), (170, 110)], cabelo["escuro"], stroke=OUT, sw=2.4))

    # Olhos
    for x in (136, 184):
        b.append(poly([(x - 13, 124), (x + 11, 120), (x + 14, 131), (x + 4, 137), (x - 11, 134)],
                      "#1b1622", stroke=OUT, sw=2.0))
        b.append('<circle cx="' + str(x - 2) + '" cy="127" r="3.2" fill="' + CREME + '"/>')
        b.append('<circle cx="' + str(x + 6) + '" cy="129" r="1.4" fill="' + acento + '" opacity="0.8"/>')

    # Nariz
    b.append(poly([(156, 138), (166, 138), (162, 154), (154, 150)], pele["escuro"], 0.9))
    b.append(poly([(158, 140), (162, 139), (162, 148), (157, 150)], pele["claro"], 0.6))

    # Boca
    if estilo == "anao":
        # Bigode e barba
        b.append(poly([(120, 150), (140, 158), (160, 154), (180, 158), (200, 150),
                       (204, 178), (190, 208), (160, 246), (130, 208), (116, 178)],
                      cabelo["base"], stroke=OUT, sw=5))
        b.append(poly([(120, 150), (140, 158), (160, 154), (160, 176), (132, 168), (118, 160)],
                      cabelo["claro"]))
        b.append(poly([(200, 150), (180, 158), (160, 154), (160, 176), (188, 168), (202, 160)],
                      cabelo["escuro"]))
        b.append(poly([(146, 176), (160, 170), (174, 176), (160, 192)], cabelo["claro"]))
        b.append(poly([(150, 196), (160, 192), (170, 196), (160, 206)], cabelo["escuro"]))
        b.append(poly([(126, 172), (140, 170), (136, 184), (124, 180)], cabelo["claro"], 0.7))
        b.append(poly([(194, 172), (180, 170), (184, 184), (196, 180)], cabelo["claro"], 0.7))
        b.append('<circle cx="120" cy="188" r="4" fill="' + QUENTE + '" stroke="' + OUT + '" stroke-width="2"/>')
    else:
        b.append(poly([(146, 166), (160, 170), (174, 166), (170, 174), (160, 176), (150, 174)],
                      "#3a2028", stroke=OUT, sw=2.4))
        b.append(poly([(152, 168), (160, 170), (168, 168), (164, 172), (160, 173), (156, 172)],
                      "#d8b8a8", 0.9))
        b.append(poly([(152, 176), (160, 178), (168, 176), (164, 181), (160, 182), (156, 181)],
                      pele["fundo"], 0.9))
        if cfg.get("presas"):
            b.append(poly([(146, 160), (154, 160), (150, 174)], "#fff3dc", stroke=OUT, sw=2.0))
            b.append(poly([(166, 160), (174, 160), (170, 174)], "#fff3dc", stroke=OUT, sw=2.0))

    # Luz de borda fria no rosto (lado esquerdo)
    b.append(path("M100,84 Q94,124 104,164 Q112,184 126,192", stroke="#cfe6ff", sw=2.6, opacity=0.45))
    # Rim quente discreto no lado direito
    b.append(path("M220,86 Q226,124 216,164 Q208,184 194,192", stroke=QUENTE, sw=2.0, opacity=0.30))

    # Emblema da raça
    b.append(poly([(160, 292), (172, 306), (160, 322), (148, 306)], acento, 0.9, stroke=OUT, sw=2.4))
    b.append(poly([(160, 292), (160, 306), (148, 306)], CREME, 0.7))

    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 360" '
        'width="320" height="360">' + "".join(b) + "</svg>"
    )


PERSONAGENS = {
    "humano": {
        "pele": {"base": "#f2b48c", "claro": mix("#f2b48c", "#fff0d6", 0.55),
                 "escuro": "#6b4a7a", "fundo": mix("#6b4a7a", "#221a2e", 0.55)},
        "cabelo": {"base": "#4a2f24", "claro": "#7a4f38", "escuro": "#2a1912"},
        "roupa": {"base": "#3b6fd4", "claro": mix("#3b6fd4", "#ffffff", 0.38),
                  "escuro": mix("#3b6fd4", "#1a1020", 0.48)},
        "acento": "#ffe2b0", "orelha": "humano", "estilo": "curto",
    },
    "elfo": {
        "pele": {"base": "#e8c9a8", "claro": mix("#e8c9a8", "#eef8ff", 0.55),
                 "escuro": "#5a4a8a", "fundo": mix("#5a4a8a", "#221a2e", 0.55)},
        "cabelo": {"base": "#8a84b8", "claro": "#d8d2f0", "escuro": "#5a5580"},
        "roupa": {"base": "#4aa8a0", "claro": mix("#4aa8a0", "#eef8ff", 0.40),
                  "escuro": mix("#4aa8a0", "#1a1020", 0.45)},
        "acento": "#d8f0ff", "orelha": "elfo", "estilo": "longo",
    },
    "orc": {
        "pele": {"base": "#6fae4a", "claro": mix("#6fae4a", "#f2e6b8", 0.45),
                 "escuro": "#2e5a3a", "fundo": mix("#2e5a3a", "#221a2e", 0.55)},
        "cabelo": {"base": "#241d2a", "claro": "#4a3f52", "escuro": "#120e16"},
        "roupa": {"base": "#b84a3a", "claro": mix("#b84a3a", "#f2c14e", 0.35),
                  "escuro": mix("#b84a3a", "#1a1020", 0.45)},
        "acento": "#f2c14e", "orelha": "orc", "estilo": "moicano", "presas": True,
    },
    "anao": {
        "pele": {"base": "#d98a5a", "claro": mix("#d98a5a", "#ffe8c0", 0.55),
                 "escuro": "#5a3a2a", "fundo": mix("#5a3a2a", "#221a2e", 0.55)},
        "cabelo": {"base": "#b05a2e", "claro": "#e08a52", "escuro": "#6e3418"},
        "roupa": {"base": "#8a5a2b", "claro": mix("#8a5a2b", "#ffd28a", 0.35),
                  "escuro": mix("#8a5a2b", "#1a1020", 0.45)},
        "acento": "#ffd28a", "orelha": "anao", "estilo": "anao",
    },
}


if __name__ == "__main__":
    for chave, cfg in PERSONAGENS.items():
        destino = SAIDA / f"retrato_{chave}.svg"
        destino.write_text(retrato(cfg), encoding="utf-8")
        print("gerado:", destino.relative_to(RAIZ))
