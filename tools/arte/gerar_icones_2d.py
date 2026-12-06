# -*- coding: utf-8 -*-
"""Gera os icones 2D de item no estilo cel-shading + low-poly.

Saida: assets/ui/icons/icone_<categoria>.svg
Os SVGs sao a fonte de arte; o jogo pode rasterizar em tempo de execucao com
Image.load_svg_from_buffer e cair no desenho procedural se o arquivo faltar.

Regras do estilo (ver docs/ESTILO_2D_E_UI.md):
- 1 silhueta com contorno escuro;
- 2 a 4 facetas chapadas, sem gradiente;
- 1 brilho creme no canto superior esquerdo;
- 1 rim light quente discreto no lado oposto;
- paleta jewel saturada.
"""
from pathlib import Path
import shutil

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets" / "ui" / "icons"
SAIDA.mkdir(parents=True, exist_ok=True)
PREVIA = RAIZ / "docs" / "arte" / "conceitos" / "icons"
PREVIA.mkdir(parents=True, exist_ok=True)

CONTORNO = "#1a1020"
CREME = "#ffe9c4"
QUENTE = "#ffb35c"

PALETA = {
    "arma":        {"base": "#7fa8ff", "claro": "#b9d0ff", "escuro": "#3f5fa8", "fundo": "#26365e"},
    "armadura":    {"base": "#ffb066", "claro": "#ffd6a8", "escuro": "#b06a3a", "fundo": "#5a3420"},
    "acessorio":   {"base": "#b06bff", "claro": "#dcc0ff", "escuro": "#6c3fa8", "fundo": "#34205e"},
    "consumivel":  {"base": "#5fe08a", "claro": "#b8f5c8", "escuro": "#2f9a5e", "fundo": "#1a4e34"},
    "material":    {"base": "#e08a4a", "claro": "#ffc08a", "escuro": "#9a4f2a", "fundo": "#4e2818"},
    "ferramenta":  {"base": "#ff8a5c", "claro": "#ffc0a0", "escuro": "#b04f34", "fundo": "#5c2a1e"},
    "achado":      {"base": "#4fe6df", "claro": "#c8fffb", "escuro": "#1f9a96", "fundo": "#0e4e4c"},
    "outro":       {"base": "#d8d2c4", "claro": "#f5efe2", "escuro": "#8a8274", "fundo": "#46423a"},
}


def pts(valores):
    return " ".join(f"{x},{y}" for x, y in valores)


def poligono(valores, preenchimento, opacidade=1.0, contorno=None, largura=3.4):
    atributos = f'fill="{preenchimento}"'
    if opacidade < 1.0:
        atributos += f' opacity="{opacidade}"'
    if contorno:
        atributos += (f' stroke="{contorno}" stroke-width="{largura}"'
                      ' stroke-linejoin="round" stroke-linecap="round"')
    return f'<polygon points="{pts(valores)}" {atributos}/>'


def caminho(d, preenchimento="none", contorno=None, largura=3.4, opacidade=1.0):
    atributos = f'fill="{preenchimento}"'
    if opacidade < 1.0:
        atributos += f' opacity="{opacidade}"'
    if contorno:
        atributos += (f' stroke="{contorno}" stroke-width="{largura}"'
                      ' stroke-linejoin="round" stroke-linecap="round"')
    return f'<path d="{d}" {atributos}/>'


def icone(nome, silhueta, facetas, brilhos=(), extras="", giro=None, clip_id=None):
    c = PALETA[nome]
    corpo = []
    if giro:
        corpo.append(f'<g transform="{giro}">')
    corpo.append(poligono(silhueta, c["base"], contorno=CONTORNO))
    if clip_id:
        corpo.append(f'<clipPath id="{clip_id}"><polygon points="{pts(silhueta)}"/></clipPath>')
        corpo.append(f'<g clip-path="url(#{clip_id})">')
    for face in facetas:
        corpo.append(poligono(face[0], face[1]))
    for brilho in brilhos:
        corpo.append(poligono(brilho[0], brilho[1], brilho[2]))
    if clip_id:
        corpo.append("</g>")
    if isinstance(extras, (tuple, list)):
        corpo.extend(extras)
    else:
        corpo.append(extras)
    if giro:
        corpo.append("</g>")
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" '
        'width="128" height="128">' + "".join(corpo) + "</svg>"
    )


def arma():
    c = PALETA["arma"]
    silhueta = [(58, 12), (72, 12), (78, 74), (64, 88), (50, 74)]
    facetas = [
        ([(58, 12), (64, 12), (64, 88), (50, 74)], c["escuro"]),
        ([(64, 12), (72, 12), (78, 74), (64, 88)], c["claro"]),
        ([(64, 16), (70, 16), (74, 72), (64, 84)], c["base"]),
    ]
    brilhos = [
        ([(60, 16), (64, 15), (64, 52), (57, 56)], CREME, 0.95),
        ([(66, 30), (69, 30), (72, 72), (66, 82)], "#ffffff", 0.28),
    ]
    extras = (
        poligono([(36, 74), (92, 74), (86, 86), (42, 86)], c["escuro"], contorno=CONTORNO),
        poligono([(36, 74), (92, 74), (89, 80), (39, 80)], c["claro"]),
        poligono([(56, 86), (72, 86), (72, 104), (56, 104)], c["fundo"], contorno=CONTORNO),
        poligono([(57, 91), (71, 91), (71, 94), (57, 94)], c["claro"], 0.8),
        poligono([(57, 98), (71, 98), (71, 101), (57, 101)], c["claro"], 0.8),
        '<circle cx="64" cy="111" r="8" fill="' + c["escuro"] + '" stroke="' + CONTORNO + '" stroke-width="3.2"/>',
        poligono([(60, 106), (64, 105), (64, 114), (59, 114)], CREME, 0.85),
        poligono([(64, 12), (72, 12), (74, 20), (64, 22)], "#ffffff", 0.22),
    )
    return icone("arma", silhueta, facetas, brilhos, extras, giro="rotate(-32 64 64)", clip_id="cl_arma")


def armadura():
    c = PALETA["armadura"]
    silhueta = [(64, 8), (110, 26), (101, 74), (64, 120), (27, 74), (18, 26)]
    facetas = [
        ([(64, 18), (28, 34), (36, 70), (64, 108)], c["claro"]),
        ([(64, 18), (100, 34), (92, 70), (64, 108)], c["base"]),
        ([(64, 108), (92, 70), (101, 74), (64, 120)], c["escuro"]),
        ([(64, 108), (36, 70), (27, 74), (64, 120)], c["escuro"]),
        ([(64, 8), (110, 26), (101, 34), (64, 18), (28, 34), (18, 26)], c["escuro"]),
    ]
    brilhos = [
        ([(60, 22), (68, 25), (67, 56), (62, 60)], CREME, 0.85),
        ([(36, 34), (44, 37), (40, 58), (32, 54)], "#ffffff", 0.22),
    ]
    extras = (
        poligono([(64, 40), (82, 64), (64, 88), (46, 64)], c["fundo"], contorno=CONTORNO, largura=2.6),
        poligono([(64, 40), (64, 64), (46, 64)], c["claro"]),
        poligono([(64, 40), (82, 64), (64, 64)], c["base"]),
        poligono([(46, 64), (64, 64), (64, 88)], c["escuro"]),
        poligono([(82, 64), (64, 64), (64, 88)], c["base"]),
        poligono([(60, 46), (64, 45), (64, 58), (58, 56)], CREME, 0.95),
        caminho("M28,40 L36,70 L64,108", contorno=QUENTE, largura=2.0, opacidade=0.45),
    )
    return icone("armadura", silhueta, facetas, brilhos, extras, clip_id="cl_armadura")


def acessorio():
    c = PALETA["acessorio"]
    silhueta = [(64, 42), (92, 72), (64, 118), (36, 72)]
    facetas = [
        ([(64, 50), (64, 76), (43, 72)], c["claro"]),
        ([(64, 50), (85, 72), (64, 76)], c["base"]),
        ([(43, 72), (64, 76), (64, 110)], c["escuro"]),
        ([(85, 72), (64, 76), (64, 110)], c["fundo"]),
    ]
    brilhos = [
        ([(61, 52), (64, 51), (64, 70), (58, 68)], CREME, 0.95),
        ([(50, 70), (57, 71), (54, 82), (47, 78)], "#ffffff", 0.25),
    ]
    extras = (
        caminho("M30,44 Q64,10 98,44", contorno="#aeb9c8", largura=4.0),
        caminho("M36,44 Q64,18 92,44", contorno="#6f7d8f", largura=1.6, opacidade=0.8),
        '<circle cx="30" cy="44" r="3.2" fill="#d8d2c4" stroke="' + CONTORNO + '" stroke-width="2"/>',
        '<circle cx="98" cy="44" r="3.2" fill="#d8d2c4" stroke="' + CONTORNO + '" stroke-width="2"/>',
        poligono([(64, 34), (72, 42), (64, 50), (56, 42)], "#e8b062", contorno=CONTORNO, largura=2.4),
        caminho("M36,72 L64,42 L92,72 L64,118 Z", contorno="#e8b062", largura=2.2, opacidade=0.85),
        poligono([(87, 58), (93, 62), (89, 70), (84, 66)], QUENTE, 0.55),
    )
    return icone("acessorio", silhueta, facetas, brilhos, extras, clip_id="cl_acessorio")


def consumivel():
    c = PALETA["consumivel"]
    silhueta = [(54, 26), (74, 26), (76, 50), (94, 80), (82, 110), (46, 110), (34, 80), (52, 50)]
    facetas = [
        ([(52, 50), (64, 50), (64, 110), (46, 110), (34, 80)], c["escuro"]),
        ([(64, 50), (76, 50), (94, 80), (82, 110), (64, 110)], c["claro"]),
        ([(64, 40), (78, 50), (94, 80), (64, 80)], c["base"]),
        ([(64, 80), (94, 80), (82, 110), (64, 110)], c["escuro"]),
    ]
    brilhos = [
        ([(52, 34), (58, 33), (53, 78), (47, 76)], CREME, 0.9),
        ([(40, 82), (48, 84), (56, 104), (46, 104)], "#ffffff", 0.2),
    ]
    extras = (
        poligono([(50, 17), (78, 17), (78, 28), (50, 28)], "#a8703f", contorno=CONTORNO, largura=3.0),
        poligono([(50, 17), (78, 17), (76, 21), (52, 21)], "#e0b070"),
        poligono([(54, 26), (74, 26), (76, 50), (52, 50)], "#bfe9d2", 0.45, contorno=CONTORNO, largura=2.6),
        poligono([(39, 84), (89, 84), (80, 103), (48, 103)], "#b8f5c8", 0.9),
        caminho("M41,84 Q64,76 87,84", contorno=CREME, largura=2.0, opacidade=0.9),
        '<circle cx="72" cy="92" r="3.2" fill="#eafff2" opacity="0.85"/>',
        '<circle cx="62" cy="98" r="2.2" fill="#eafff2" opacity="0.7"/>',
        '<circle cx="78" cy="100" r="1.7" fill="#eafff2" opacity="0.6"/>',
        caminho("M34,80 L46,110 L82,110 L94,80", contorno=CONTORNO, largura=3.0, opacidade=0.6),
    )
    return icone("consumivel", silhueta, facetas, brilhos, extras, clip_id="cl_consumivel")


def material():
    c = PALETA["material"]
    silhueta = [(24, 78), (36, 46), (62, 28), (94, 40), (110, 70), (94, 100), (58, 112), (32, 96)]
    facetas = [
        ([(36, 46), (62, 28), (94, 40), (66, 72)], c["claro"]),
        ([(24, 78), (36, 46), (66, 72), (58, 112), (32, 96)], c["base"]),
        ([(94, 40), (110, 70), (94, 100), (58, 112), (66, 72)], c["escuro"]),
        ([(66, 72), (94, 100), (58, 112)], c["fundo"]),
    ]
    brilhos = [
        ([(38, 50), (46, 42), (52, 58), (42, 64)], CREME, 0.7),
        ([(66, 84), (78, 70), (86, 84), (74, 96)], c["claro"], 0.55),
    ]
    extras = (
        poligono([(50, 62), (64, 44), (73, 58), (61, 71)], "#4fe6df", contorno=CONTORNO, largura=2.0),
        poligono([(73, 58), (87, 50), (94, 64), (80, 74)], "#2fbfc0", contorno=CONTORNO, largura=2.0),
        poligono([(56, 76), (69, 66), (76, 80), (64, 91)], "#1f9a96", contorno=CONTORNO, largura=2.0),
        poligono([(58, 54), (64, 49), (67, 58), (61, 62)], "#c8fffb", 0.9),
        poligono([(78, 57), (84, 54), (86, 62), (80, 65)], "#c8fffb", 0.8),
        '<circle cx="84" cy="86" r="2.2" fill="#ffe9c4" opacity="0.85"/>',
        '<circle cx="40" cy="80" r="1.6" fill="#ffe9c4" opacity="0.7"/>',
    )
    return icone("material", silhueta, facetas, brilhos, extras, clip_id="cl_material")


def ferramenta():
    c = PALETA["ferramenta"]
    silhueta = [(56, 38), (72, 38), (68, 118), (60, 118)]
    facetas = [
        ([(56, 38), (64, 38), (64, 118), (60, 118)], "#8a5a34"),
        ([(64, 38), (72, 38), (68, 118), (64, 118)], "#c08a52"),
    ]
    brilhos = [([(62, 44), (64, 44), (63, 112), (61, 112)], CREME, 0.5)]
    extras = (
        poligono([(28, 18), (96, 18), (102, 44), (92, 56), (32, 56), (22, 44)], c["base"], contorno=CONTORNO),
        poligono([(28, 18), (96, 18), (90, 28), (34, 28)], c["claro"]),
        poligono([(28, 18), (34, 28), (32, 56), (22, 44)], c["escuro"]),
        poligono([(96, 18), (102, 44), (92, 56), (90, 28)], c["fundo"]),
        poligono([(34, 28), (90, 28), (88, 34), (36, 34)], CREME, 0.55),
        poligono([(40, 44), (52, 44), (52, 50), (40, 50)], c["fundo"], 0.65),
        poligono([(44, 72), (66, 72), (66, 76), (44, 76)], "#5c2a1e", 0.8),
        poligono([(44, 84), (66, 84), (66, 88), (44, 88)], "#5c2a1e", 0.8),
        '<circle cx="64" cy="34" r="3" fill="#ffb35c" opacity="0.9"/>',
    )
    return icone("ferramenta", silhueta, facetas, brilhos, extras, giro="rotate(-24 64 64)", clip_id="cl_ferramenta")


def achado():
    c = PALETA["achado"]
    silhueta = [(64, 8), (96, 18), (112, 46), (108, 82), (86, 108), (54, 116), (26, 100), (14, 68), (24, 32), (44, 14)]
    facetas = [
        ([(64, 8), (96, 18), (84, 44), (64, 38), (46, 30), (44, 14)], c["claro"]),
        ([(44, 14), (24, 32), (14, 68), (38, 70), (48, 44)], c["base"]),
        ([(96, 18), (112, 46), (108, 82), (84, 70), (84, 44)], c["escuro"]),
        ([(14, 68), (26, 100), (54, 116), (64, 100), (38, 88)], c["fundo"]),
        ([(84, 44), (84, 70), (64, 94), (48, 72), (48, 44), (64, 38)], c["base"]),
        ([(26, 100), (54, 116), (64, 100), (48, 92)], c["fundo"]),
    ]
    brilhos = [
        ([(54, 26), (74, 22), (68, 44), (50, 48)], CREME, 0.96),
        ([(58, 28), (67, 26), (64, 38), (54, 40)], "#ffffff", 0.6),
        ([(84, 46), (88, 60), (78, 66), (76, 52)], CREME, 0.22),
    ]
    extras = (
        poligono([(92, 22), (95, 32), (105, 35), (95, 38), (92, 48), (89, 38), (79, 35), (89, 32)], QUENTE, 0.9),
        '<circle cx="70" cy="82" r="2.4" fill="#ffe9c4" opacity="0.8"/>',
        '<circle cx="42" cy="54" r="1.8" fill="#ffe9c4" opacity="0.65"/>',
        caminho("M14,68 Q24,32 64,8", contorno="#c8fffb", largura=1.8, opacidade=0.35),
    )
    return icone("achado", silhueta, facetas, brilhos, extras, clip_id="cl_achado")


def outro():
    c = PALETA["outro"]
    silhueta = [(38, 50), (90, 50), (104, 90), (84, 114), (44, 114), (24, 90)]
    facetas = [
        ([(38, 50), (58, 50), (52, 114), (44, 114), (24, 90)], c["escuro"]),
        ([(58, 50), (90, 50), (104, 90), (84, 114), (74, 114)], c["claro"]),
        ([(58, 50), (74, 114), (52, 114)], c["base"]),
        ([(74, 60), (90, 50), (104, 90), (84, 114), (74, 114)], c["base"]),
    ]
    brilhos = [
        ([(38, 56), (48, 56), (46, 88), (34, 84)], CREME, 0.55),
        ([(66, 58), (76, 58), (74, 80), (64, 80)], "#ffffff", 0.18),
    ]
    extras = (
        poligono([(48, 36), (80, 36), (86, 52), (42, 52)], "#b8a88a", contorno=CONTORNO, largura=3.0),
        poligono([(48, 36), (80, 36), (78, 40), (50, 40)], "#e0d2b8"),
        caminho("M52,36 Q64,26 76,36", contorno="#6b5a45", largura=3.0),
        '<circle cx="64" cy="42" r="3" fill="#ffd23f" stroke="' + CONTORNO + '" stroke-width="1.6"/>',
        '<circle cx="50" cy="102" r="7" fill="#e8b062" stroke="' + CONTORNO + '" stroke-width="2.4"/>',
        '<circle cx="66" cy="106" r="5.5" fill="#ffd23f" stroke="' + CONTORNO + '" stroke-width="2.2"/>',
        poligono([(48, 99), (52, 98), (52, 105), (48, 106)], CREME, 0.7),
    )
    return icone("outro", silhueta, facetas, brilhos, extras, clip_id="cl_outro")


GERADORES = {
    "arma": arma,
    "armadura": armadura,
    "acessorio": acessorio,
    "consumivel": consumivel,
    "material": material,
    "ferramenta": ferramenta,
    "achado": achado,
    "outro": outro,
}


if __name__ == "__main__":
    for chave, gerar in GERADORES.items():
        destino = SAIDA / f"icone_{chave}.svg"
        destino.write_text(gerar(), encoding="utf-8")
        shutil.copy2(destino, PREVIA / destino.name)
        print("gerado:", destino.relative_to(RAIZ))
