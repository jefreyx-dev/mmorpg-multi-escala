# -*- coding: utf-8 -*-
"""Gera os icones de habilidade e de estado (Marco 35).

Saida:
  assets/ui/icons/habilidade_<tipo>.svg   (7 tipos do data/habilidades.json)
  assets/ui/icons/estado_<chave>.svg      (6 estados do HUD)

Mesma gramatica de docs/ESTILO_2D_E_UI.md: silhueta fechada com contorno
ameixa, 2 a 4 facetas chapadas, um brilho creme e um rim quente discreto.
Cada escola tem silhueta propria (a cor sozinha nunca identifica o icone).

Os helpers de desenho vem de gerar_icones_2d.py para manter os dois geradores
com a mesma assinatura de SVG.
"""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from gerar_icones_2d import (  # noqa: E402
    CREME, CONTORNO, QUENTE, caminho, poligono, pts,
)

RAIZ = Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets" / "ui" / "icons"
SAIDA.mkdir(parents=True, exist_ok=True)
PREVIA = RAIZ / "docs" / "arte" / "conceitos" / "icons"
PREVIA.mkdir(parents=True, exist_ok=True)

# Escola -> cores. A silhueta muda junto com a cor.
PALETA = {
    "dano":       {"base": "#ff5a5f", "claro": "#ffb0a8", "escuro": "#a02c3a", "fundo": "#4e1520"},
    "defesa":     {"base": "#7fa8ff", "claro": "#c3d7ff", "escuro": "#3a5aa8", "fundo": "#1c2c52"},
    "cura":       {"base": "#2fbfa0", "claro": "#a8f0d8", "escuro": "#177a62", "fundo": "#0c3a30"},
    "buff":       {"base": "#9bd94a", "claro": "#d8f5a0", "escuro": "#5a8a22", "fundo": "#2c4410"},
    "utilidade":  {"base": "#4fe6df", "claro": "#c8fffb", "escuro": "#1f9a96", "fundo": "#0e4e4c"},
    "especifica": {"base": "#b06bff", "claro": "#dcc0ff", "escuro": "#6c3fa8", "fundo": "#34205e"},
    "mista":      {"base": "#ffb066", "claro": "#ffd6a8", "escuro": "#b06a3a", "fundo": "#5a3420"},
    "bencao":     {"base": "#ffe6b8", "claro": "#fff6e0", "escuro": "#c89a52", "fundo": "#5a4422"},
    "maldicao":   {"base": "#ff2e88", "claro": "#ff9cc4", "escuro": "#a01050", "fundo": "#4e0828"},
    "sangramento": {"base": "#ff5a5f", "claro": "#ffb0a8", "escuro": "#a02c3a", "fundo": "#4e1520"},
    "envenenado": {"base": "#5fe08a", "claro": "#b8f5c8", "escuro": "#2f9a5e", "fundo": "#1a4e34"},
    "cansado":    {"base": "#8fae5a", "claro": "#cfe0a8", "escuro": "#566f2a", "fundo": "#26340f"},
    "sono":       {"base": "#93b6ff", "claro": "#d6e4ff", "escuro": "#3a5aa8", "fundo": "#1c2c52"},
}

# Nomes que o HUD mostra nas fichas de estado.
ROTULOS_ESTADO = {
    "bencao": "BÃªnÃ§Ã£o",
    "maldicao": "MaldiÃ§Ã£o",
    "sangramento": "Sangramento",
    "envenenado": "Envenenado",
    "cansado": "Cansado",
    "sono": "Sono",
}


def estrela(cx, cy, r_ext, r_int, pontas, giro=-90.0):
    """Estrela de pontas alternadas; a base do low-poly e nao um circulo."""
    valores = []
    passo = math.pi / pontas
    inicio = math.radians(giro)
    for i in range(pontas * 2):
        raio = r_ext if i % 2 == 0 else r_int
        angulo = inicio + i * passo
        valores.append((cx + raio * math.cos(angulo), cy + raio * math.sin(angulo)))
    return valores


def circulo_pts(cx, cy, r, lados=10, giro=-90.0):
    return estrela(cx, cy, r, r, lados, giro)


def arco(cx, cy, r, a0, a1, passos=16):
    """Amostra um arco em graus (a1 pode ser maior ou menor que a0)."""
    valores = []
    for i in range(passos + 1):
        angulo = math.radians(a0 + (a1 - a0) * i / passos)
        valores.append((cx + r * math.cos(angulo), cy + r * math.sin(angulo)))
    return valores


def engrenagem(cx, cy, r_ext, r_int, dentes):
    """Cog de dentes trapezoidais, 3 pontos por dente (sem autointersecao)."""
    valores = []
    passo = 2 * math.pi / dentes
    for i in range(dentes):
        a = i * passo - math.pi / 2
        valores.append((cx + r_ext * math.cos(a - passo * 0.19), cy + r_ext * math.sin(a - passo * 0.19)))
        valores.append((cx + r_ext * math.cos(a + passo * 0.19), cy + r_ext * math.sin(a + passo * 0.19)))
        valores.append((cx + r_int * math.cos(a + passo * 0.5), cy + r_int * math.sin(a + passo * 0.5)))
    return valores


def peca(nome, silhueta, facetas, brilhos=(), extras="", clip_id=None):
    """Monta o SVG de uma peca.

    Diferente de gerar_icones_2d.icone, a paleta vem deste arquivo e as facetas
    aceitam opacidade: (pontos, cor) ou (pontos, cor, opacidade).
    """
    c = PALETA[nome]
    corpo = [poligono(silhueta, c["base"], contorno=CONTORNO)]
    if clip_id:
        corpo.append(f'<clipPath id="{clip_id}"><polygon points="{pts(silhueta)}"/></clipPath>')
        corpo.append(f'<g clip-path="url(#{clip_id})">')
    for face in facetas:
        opacidade = face[2] if len(face) > 2 else 1.0
        corpo.append(poligono(face[0], face[1], opacidade))
    for brilho in brilhos:
        corpo.append(poligono(brilho[0], brilho[1], brilho[2]))
    if clip_id:
        corpo.append("</g>")
    if isinstance(extras, (tuple, list)):
        corpo.extend(extras)
    else:
        corpo.append(extras)
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" '
        'width="128" height="128">' + "".join(corpo) + "</svg>"
    )


# ---------------------------------------------------------------- habilidades


def dano():
    c = PALETA["dano"]
    silhueta = estrela(64, 64, 58, 25, 8, -90)
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.92),
        (estrela(64, 64, 40, 18, 8, -90), c["base"], 0.9),
    ]
    brilhos = [
        ([(60, 40), (66, 38), (70, 62), (62, 66)], CREME, 0.9),
    ]
    extras = (
        poligono(estrela(64, 64, 20, 8, 4, -90), c["claro"], 0.85),
        caminho("M26,30 L44,48", contorno=CREME, largura=3.0, opacidade=0.55),
        caminho("M102,98 L86,82", contorno=QUENTE, largura=2.4, opacidade=0.5),
        poligono([(90, 20), (96, 20), (96, 40), (90, 40)], QUENTE, 0.5),
    )
    return peca("dano", silhueta, facetas, brilhos, extras, clip_id="cl_dano")


def defesa():
    c = PALETA["defesa"]
    silhueta = [(64, 8), (110, 24), (102, 66), (84, 98), (64, 120), (44, 98), (26, 66), (18, 24)]
    facetas = [
        ([(64, 18), (20, 30), (30, 64), (64, 108)], c["claro"], 0.55),
        ([(64, 18), (100, 30), (94, 66), (64, 108)], c["base"], 0.9),
        ([(64, 96), (84, 90), (64, 120), (44, 90)], c["escuro"], 0.92),
    ]
    brilhos = [
        ([(58, 22), (66, 24), (64, 52), (56, 50)], CREME, 0.85),
    ]
    extras = (
        poligono([(64, 84), (30, 44), (30, 60), (64, 100), (98, 60), (98, 44)],
                 c["claro"], contorno=CONTORNO, largura=2.6),
        poligono([(64, 74), (44, 54), (44, 60), (64, 84), (84, 60), (84, 54)], c["base"], 0.85),
        caminho("M18,24 L64,120 L110,24", contorno=QUENTE, largura=1.8, opacidade=0.35),
    )
    return peca("defesa", silhueta, facetas, brilhos, extras, clip_id="cl_defesa")


def cura():
    c = PALETA["cura"]
    silhueta = [(64, 8), (92, 30), (104, 64), (96, 98), (64, 120), (32, 98), (24, 64), (36, 30)]
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        ([(64, 20), (86, 44), (78, 78), (64, 104)], c["base"], 0.85),
    ]
    brilhos = [
        ([(58, 20), (66, 22), (62, 58), (55, 52)], CREME, 0.55),
        ([(46, 92), (60, 100), (66, 110), (52, 106)], c["claro"], 0.35),
    ]
    extras = (
        caminho("M64,22 L64,108", contorno=c["fundo"], largura=2.4, opacidade=0.55),
        poligono([(58, 42), (70, 42), (70, 56), (84, 56), (84, 68), (70, 68),
                  (70, 82), (58, 82), (58, 68), (44, 68), (44, 56), (58, 56)],
                 c["claro"], contorno=CONTORNO, largura=2.6),
        poligono([(58, 42), (64, 42), (64, 68), (44, 68), (44, 56), (58, 56)], CREME, 0.6),
        caminho("M36,30 Q52,60 32,98", contorno=c["claro"], largura=1.6, opacidade=0.45),
    )
    return peca("cura", silhueta, facetas, brilhos, extras, clip_id="cl_cura")


def buff():
    c = PALETA["buff"]
    silhueta = [(64, 6), (80, 34), (86, 56), (104, 80), (98, 104), (82, 120),
                (46, 120), (30, 104), (24, 80), (42, 56), (48, 34)]
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        ([(64, 18), (84, 62), (96, 92), (64, 112)], c["claro"], 0.45),
    ]
    brilhos = [
        ([(58, 24), (64, 22), (60, 74), (53, 68)], CREME, 0.7),
    ]
    extras = (
        poligono([(64, 34), (90, 64), (74, 64), (64, 50), (54, 64), (38, 64)],
                 CREME, contorno=CONTORNO, largura=2.6),
        poligono([(64, 62), (84, 88), (70, 88), (64, 78), (58, 88), (44, 88)],
                 c["claro"], contorno=CONTORNO, largura=2.4),
        caminho("M24,80 Q40,96 34,116", contorno=QUENTE, largura=2.2, opacidade=0.5),
    )
    return peca("buff", silhueta, facetas, brilhos, extras, clip_id="cl_buff")


def utilidade():
    c = PALETA["utilidade"]
    silhueta = engrenagem(64, 64, 58, 44, 8)
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        (circulo_pts(64, 64, 46, 10), c["base"], 0.7),
    ]
    brilhos = [
        ([(46, 34), (58, 28), (52, 52), (40, 50)], CREME, 0.75),
    ]
    extras = (
        poligono(circulo_pts(64, 64, 21, 8), c["fundo"], contorno=CONTORNO, largura=3.0),
        poligono([(58, 54), (70, 54), (70, 74), (58, 74)], c["claro"], 0.8),
        caminho("M96,32 L106,22", contorno=QUENTE, largura=2.2, opacidade=0.5),
    )
    return peca("utilidade", silhueta, facetas, brilhos, extras, clip_id="cl_utilidade")


def especifica():
    c = PALETA["especifica"]
    silhueta = estrela(64, 64, 58, 26, 6, -90)
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        (estrela(64, 64, 40, 18, 6, -90), c["base"], 0.75),
    ]
    brilhos = [
        ([(60, 30), (66, 32), (64, 62), (58, 58)], CREME, 0.85),
    ]
    extras = (
        poligono(estrela(64, 64, 30, 13, 6, -90), c["claro"], contorno=CONTORNO, largura=2.4),
        poligono([(64, 50), (74, 64), (64, 78), (54, 64)], c["fundo"], 0.9),
        caminho("M64,50 L64,78", contorno=QUENTE, largura=2.0, opacidade=0.6),
        '<circle cx="64" cy="64" r="4.5" fill="' + CREME + '" opacity="0.95"/>',
    )
    return peca("especifica", silhueta, facetas, brilhos, extras, clip_id="cl_especifica")


def mista():
    c = PALETA["mista"]
    silhueta = circulo_pts(64, 64, 56, 12)
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], "#2fbfa0", 1.0),
        ([(64, -20), (150, -20), (150, 150), (64, 150)], "#ff5a5f", 1.0),
        ([(40, 18), (64, 12), (64, 50), (44, 44)], c["claro"], 0.45),
        ([(64, 90), (86, 96), (78, 112), (64, 116)], c["escuro"], 0.35),
    ]
    brilhos = [
        ([(46, 34), (54, 28), (50, 46), (42, 48)], CREME, 0.8),
    ]
    extras = (
        caminho("M64,10 L64,118", contorno=CREME, largura=3.0, opacidade=0.9),
        caminho("M64,10 L64,118", contorno=CONTORNO, largura=1.0, opacidade=0.5),
        poligono([(64, 52), (74, 64), (64, 76), (54, 64)], CREME, 0.95),
        '<circle cx="88" cy="46" r="3.0" fill="' + CREME + '" opacity="0.7"/>',
        '<circle cx="40" cy="82" r="2.4" fill="' + CREME + '" opacity="0.5"/>',
        caminho("M32,28 Q22,40 26,56", contorno=c["claro"], largura=1.8, opacidade=0.5),
    )
    return peca("mista", silhueta, facetas, brilhos, extras, clip_id="cl_mista")


# -------------------------------------------------------------------- estados


def bencao():
    c = PALETA["bencao"]
    silhueta = estrela(64, 64, 58, 38, 8, -90)
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.55),
        (circulo_pts(64, 64, 30, 10), c["claro"], 0.9),
    ]
    brilhos = [
        ([(52, 40), (64, 34), (62, 58), (48, 58)], "#ffffff", 0.5),
    ]
    extras = (
        poligono(circulo_pts(64, 64, 16, 8), CREME, contorno=CONTORNO, largura=2.4),
        '<circle cx="64" cy="64" r="6" fill="#ffffff" opacity="0.9"/>',
        caminho("M64,64 L100,28", contorno=QUENTE, largura=2.4, opacidade=0.4),
        caminho("M64,64 L24,96", contorno=QUENTE, largura=2.0, opacidade=0.3),
    )
    return peca("bencao", silhueta, facetas, brilhos, extras, clip_id="cl_bencao")


def maldicao():
    c = PALETA["maldicao"]
    silhueta = [(8, 64), (32, 34), (64, 26), (96, 34), (120, 64),
                (96, 94), (64, 102), (32, 94)]
    facetas = [
        ([(8, 64), (32, 34), (64, 26), (64, 64)], c["escuro"], 0.85),
        ([(8, 64), (32, 94), (64, 102), (64, 64)], c["base"], 0.9),
        ([(120, 64), (96, 34), (64, 26), (64, 64)], c["claro"], 0.35),
    ]
    brilhos = [
        ([(30, 52), (44, 42), (50, 60), (36, 66)], CREME, 0.55),
    ]
    extras = (
        poligono(circulo_pts(64, 64, 22, 8), c["fundo"], contorno=CONTORNO, largura=2.8),
        poligono([(60, 44), (68, 44), (70, 64), (64, 74), (61, 64)], CREME, 0.9),
        caminho("M64,26 L64,44", contorno=CONTORNO, largura=1.6, opacidade=0.6),
        caminho("M40,34 L52,48 L44,60", contorno=c["escuro"], largura=1.8, opacidade=0.8),
    )
    return peca("maldicao", silhueta, facetas, brilhos, extras, clip_id="cl_maldicao")


def sangramento():
    c = PALETA["sangramento"]
    silhueta = [(64, 8), (80, 40), (96, 72), (98, 92), (86, 110), (64, 118),
                (42, 110), (30, 92), (32, 72), (48, 40)]
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        ([(64, 20), (86, 62), (90, 92), (64, 112)], c["claro"], 0.4),
    ]
    brilhos = [
        ([(58, 26), (64, 24), (58, 66), (50, 58)], CREME, 0.65),
    ]
    extras = (
        caminho("M40,76 L56,84 L50,92 L72,98", contorno=c["fundo"], largura=7.0),
        caminho("M40,76 L56,84 L50,92 L72,98", contorno=c["claro"], largura=2.2, opacidade=0.95),
        poligono([(70, 96), (77, 106), (72, 116), (66, 105)], c["escuro"], 0.9),
        '<circle cx="78" cy="58" r="2.6" fill="' + c["claro"] + '" opacity="0.75"/>',
    )
    return peca("sangramento", silhueta, facetas, brilhos, extras, clip_id="cl_sangramento")


def envenenado():
    c = PALETA["envenenado"]
    silhueta = [(64, 6), (80, 38), (96, 68), (98, 90), (86, 110), (64, 118),
                (42, 110), (30, 90), (32, 68), (48, 38)]
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        ([(64, 18), (88, 66), (92, 92), (64, 112)], c["claro"], 0.35),
    ]
    brilhos = [
        ([(58, 24), (64, 22), (58, 64), (50, 56)], CREME, 0.6),
    ]
    extras = (
        '<circle cx="58" cy="74" r="9" fill="' + c["claro"] + '" stroke="' + CONTORNO + '" stroke-width="2"/>',
        '<circle cx="76" cy="62" r="6.5" fill="' + c["claro"] + '" stroke="' + CONTORNO + '" stroke-width="1.8"/>',
        '<circle cx="70" cy="90" r="5" fill="' + c["claro"] + '" stroke="' + CONTORNO + '" stroke-width="1.8"/>',
        '<circle cx="55" cy="71" r="3" fill="#ffffff" opacity="0.7"/>',
        '<circle cx="74" cy="60" r="2" fill="#ffffff" opacity="0.6"/>',
        caminho("M40,100 Q56,108 74,102", contorno=c["fundo"], largura=2.0, opacidade=0.6),
    )
    return peca("envenenado", silhueta, facetas, brilhos, extras, clip_id="cl_envenenado")


def cansado():
    c = PALETA["cansado"]
    silhueta = [(64, 120), (26, 74), (46, 74), (46, 18), (82, 18), (82, 74), (102, 74)]
    facetas = [
        ([(-20, -20), (64, -20), (64, 150), (-20, 150)], c["escuro"], 0.9),
        ([(64, 18), (82, 18), (82, 74), (102, 74), (64, 104)], c["claro"], 0.35),
    ]
    brilhos = [
        ([(56, 22), (64, 20), (64, 70), (56, 72)], CREME, 0.6),
    ]
    extras = (
        poligono([(50, 24), (78, 24), (78, 30), (50, 30)], c["fundo"], 0.75),
        poligono([(50, 36), (78, 36), (78, 42), (50, 42)], c["fundo"], 0.75),
        poligono([(50, 48), (78, 48), (78, 54), (50, 54)], c["fundo"], 0.75),
        caminho("M30,86 L64,116 L98,86", contorno=QUENTE, largura=2.2, opacidade=0.45),
    )
    return peca("cansado", silhueta, facetas, brilhos, extras, clip_id="cl_cansado")


def sono():
    c = PALETA["sono"]
    # Crescente: arco externo (C1) + arco interno (C2) entre as duas pontas.
    externo = arco(64, 64, 56, 56.6, 303.4, 24)
    interno = arco(84, 64, 48, -77.9, -282.1, 22)
    silhueta = externo + interno
    facetas = [
        ([(64, 12), (96, 34), (92, 64), (64, 58)], c["claro"], 0.45),
        ([(64, 70), (90, 76), (84, 104), (64, 116)], c["escuro"], 0.28),
    ]
    brilhos = [
        ([(52, 26), (60, 20), (56, 58), (48, 52)], CREME, 0.5),
    ]
    borda = arco(64, 64, 46, 118, 242, 10)
    extras = (
        caminho("M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in borda),
                contorno=CREME, largura=3.4, opacidade=0.4),
        caminho("M88,58 L106,58 L88,76 L106,76", contorno=CREME, largura=4.0, opacidade=0.95),
        caminho("M104,32 L116,32 L104,44 L116,44", contorno=c["claro"], largura=2.6, opacidade=0.85),
        '<circle cx="78" cy="88" r="2.4" fill="' + CREME + '" opacity="0.6"/>',
    )
    return peca("sono", silhueta, facetas, brilhos, extras, clip_id="cl_sono")


GERADORES = {
    "dano": dano,
    "defesa": defesa,
    "cura": cura,
    "buff": buff,
    "utilidade": utilidade,
    "especifica": especifica,
    "mista": mista,
    "bencao": bencao,
    "maldicao": maldicao,
    "sangramento": sangramento,
    "envenenado": envenenado,
    "cansado": cansado,
    "sono": sono,
}

TIPOS = ["dano", "defesa", "cura", "buff", "utilidade", "especifica", "mista"]
ESTADOS = ["bencao", "maldicao", "sangramento", "envenenado", "cansado", "sono"]


if __name__ == "__main__":
    import shutil

    for chave, gerar in GERADORES.items():
        prefixo = "estado" if chave in ESTADOS else "habilidade"
        destino = SAIDA / f"{prefixo}_{chave}.svg"
        destino.write_text(gerar(), encoding="utf-8")
        shutil.copy2(destino, PREVIA / destino.name)
        print("gerado:", destino.relative_to(RAIZ))
