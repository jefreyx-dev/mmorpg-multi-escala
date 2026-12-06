#!/usr/bin/env python3
"""Validador dos personagens e do contrato de esqueleto.

Le glTF/GLB sem depender de Blender ou de bibliotecas externas. Confere:

- lista e ordem dos 65 ossos contra data/contrato_esqueleto.json;
- malhas skinnadas, materiais, texturas e animacoes;
- contagem de triangulos, vertices e caixa delimitadora;
- tamanho das texturas e peso do arquivo;
- divergencia de rest pose entre cada corpo e a referencia.

Uso:
    python tools/validar_personagens.py
    python tools/validar_personagens.py --json docs/relatorio_personagens.json
    python tools/validar_personagens.py --markdown docs/RELATORIO_PERSONAGENS.md
"""

from __future__ import annotations

import argparse
import base64
import json
import math
import struct
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
CONTRATO_PADRAO = RAIZ / "data" / "contrato_esqueleto.json"

MODELOS_PADRAO = [
    ("humano", "Masculino", "assets/characters/Superhero_Male_FullBody.gltf"),
    ("humano", "Feminino", "assets/characters/Superhero_Female_FullBody.gltf"),
    ("elfo", "Masculino", "assets/characters/characters - fantasy races kit Quaternius/Elf_Male.glb"),
    ("elfo", "Feminino", "assets/characters/characters - fantasy races kit Quaternius/Elf_Female.glb"),
    ("orc", "Masculino", "assets/characters/characters - fantasy races kit Quaternius/Orc_Male.glb"),
    ("orc", "Feminino", "assets/characters/characters - fantasy races kit Quaternius/Orc_Female.glb"),
]

REFERENCIA_PADRAO = "assets/characters/Superhero_Male_FullBody.gltf"
ANIMACOES_PADRAO = "assets/animations/UAL1_Standard.glb"


def carregar_gltf(caminho: Path) -> tuple[dict, bytes | None]:
    dados = caminho.read_bytes()
    if caminho.suffix.lower() == ".gltf":
        return json.loads(dados.decode("utf-8")), None
    if len(dados) < 12:
        raise ValueError("GLB truncado")
    magic, versao, _ = struct.unpack_from("<III", dados, 0)
    if magic != 0x46546C67:
        raise ValueError("assinatura GLB invalida")
    if versao != 2:
        raise ValueError(f"versao GLB inesperada: {versao}")
    offset = 12
    js = None
    bin_chunk = None
    while offset + 8 <= len(dados):
        tamanho, tipo = struct.unpack_from("<II", dados, offset)
        offset += 8
        trecho = dados[offset:offset + tamanho]
        offset += tamanho
        if tipo == 0x4E4F534A:
            js = json.loads(trecho.decode("utf-8"))
        elif tipo == 0x004E4942:
            bin_chunk = trecho
    if js is None:
        raise ValueError("GLB sem chunk JSON")
    return js, bin_chunk


def bytes_do_buffer(js: dict, bin_chunk: bytes | None, indice: int, base: Path) -> bytes:
    buffer = js["buffers"][indice]
    uri = buffer.get("uri")
    if uri is None:
        if bin_chunk is None:
            raise ValueError("buffer sem uri e sem chunk BIN")
        return bin_chunk
    if uri.startswith("data:"):
        return base64.b64decode(uri.split(",", 1)[1])
    return (base / uri).read_bytes()


def tamanho_imagem(dados: bytes) -> tuple[int, int] | None:
    if dados[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", dados[16:24])
    if dados[:2] == b"\xff\xd8":
        pos = 2
        while pos + 9 < len(dados):
            if dados[pos] != 0xFF:
                pos += 1
                continue
            marcador = dados[pos + 1]
            if marcador in (0xD8, 0xD9, 0x00, 0x01) or 0xD0 <= marcador <= 0xD7:
                pos += 2
                continue
            tamanho = struct.unpack(">H", dados[pos + 2:pos + 4])[0]
            if marcador in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7,
                            0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                altura, largura = struct.unpack(">HH", dados[pos + 5:pos + 9])
                return largura, altura
            pos += 2 + tamanho
    return None


def nomes_dos_nos(js: dict) -> list[str]:
    return [str(no.get("name", "")) for no in js.get("nodes", [])]


def ossos_do_skin(js: dict) -> list[str]:
    nomes = nomes_dos_nos(js)
    skins = js.get("skins", [])
    if not skins:
        return []
    return [nomes[i] for i in skins[0].get("joints", [])]


def pose_repouso(js: dict) -> dict[str, dict]:
    nomes = nomes_dos_nos(js)
    skins = js.get("skins", [])
    if not skins:
        return {}
    pose = {}
    for indice in skins[0].get("joints", []):
        no = js["nodes"][indice]
        pose[nomes[indice]] = {
            "translation": no.get("translation", [0.0, 0.0, 0.0]),
            "rotation": no.get("rotation", [0.0, 0.0, 0.0, 1.0]),
            "scale": no.get("scale", [1.0, 1.0, 1.0]),
        }
    return pose


def angulo_quaternion(a: list[float], b: list[float]) -> float:
    produto = sum(x * y for x, y in zip(a, b))
    produto = max(-1.0, min(1.0, abs(produto)))
    return math.degrees(2.0 * math.acos(produto))


def comparar_pose(referencia: dict, alvo: dict) -> dict:
    angulos = []
    translacoes = []
    for nome, pose_ref in referencia.items():
        pose_alvo = alvo.get(nome)
        if pose_alvo is None:
            continue
        angulos.append(angulo_quaternion(pose_ref["rotation"], pose_alvo["rotation"]))
        translacoes.append(max(
            abs(x - y) for x, y in zip(pose_ref["translation"], pose_alvo["translation"])
        ))
    if not angulos:
        return {"ossos_comparados": 0}
    return {
        "ossos_comparados": len(angulos),
        "angulo_medio_graus": round(sum(angulos) / len(angulos), 2),
        "angulo_maximo_graus": round(max(angulos), 2),
        "translacao_maxima_m": round(max(translacoes), 4),
        "ossos_acima_de_10_graus": sum(1 for a in angulos if a > 10.0),
    }


def estatisticas(caminho: Path, contrato: dict, referencia: dict | None) -> dict:
    js, bin_chunk = carregar_gltf(caminho)
    base = caminho.parent
    acessores = js.get("accessors", [])
    triangulos = 0
    vertices = 0
    minimos = [math.inf, math.inf, math.inf]
    maximos = [-math.inf, -math.inf, -math.inf]
    for malha in js.get("meshes", []):
        for primitivo in malha.get("primitives", []):
            if primitivo.get("mode", 4) != 4:
                continue
            atributos = primitivo.get("attributes", {})
            if "POSITION" not in atributos:
                continue
            posicao = acessores[atributos["POSITION"]]
            vertices += int(posicao.get("count", 0))
            if "indices" in primitivo:
                triangulos += int(acessores[primitivo["indices"]].get("count", 0)) // 3
            else:
                triangulos += int(posicao.get("count", 0)) // 3
            if "min" in posicao and "max" in posicao:
                for i in range(3):
                    minimos[i] = min(minimos[i], float(posicao["min"][i]))
                    maximos[i] = max(maximos[i], float(posicao["max"][i]))
    caixa = [round(maximos[i] - minimos[i], 3) for i in range(3)] if minimos[0] != math.inf else [0, 0, 0]

    ossos = ossos_do_skin(js)
    nomes = nomes_dos_nos(js)
    malhas_skinnadas = [
        nomes[i] for i, no in enumerate(js.get("nodes", []))
        if "skin" in no and "mesh" in no
    ]
    materiais = js.get("materials", [])
    imagens = []
    for imagem in js.get("images", []):
        dados = None
        if "bufferView" in imagem:
            view = js["bufferViews"][imagem["bufferView"]]
            buffer = bytes_do_buffer(js, bin_chunk, view["buffer"], base)
            inicio = view.get("byteOffset", 0)
            dados = buffer[inicio:inicio + view["byteLength"]]
        elif "uri" in imagem and not str(imagem["uri"]).startswith("data:"):
            caminho_img = base / str(imagem["uri"])
            if caminho_img.exists():
                dados = caminho_img.read_bytes()
        elif "uri" in imagem:
            dados = base64.b64decode(str(imagem["uri"]).split(",", 1)[1])
        tamanho = tamanho_imagem(dados) if dados else None
        imagens.append({
            "nome": imagem.get("name", ""),
            "tamanho": list(tamanho) if tamanho else None,
            "kb": round(len(dados) / 1024) if dados else 0,
        })

    escala_armature = None
    for no in js.get("nodes", []):
        if str(no.get("name", "")).lower() in ("armature", "skeleton3d"):
            escala_armature = no.get("scale", [1.0, 1.0, 1.0])
            break

    try:
        arquivo_relativo = str(caminho.relative_to(RAIZ))
    except ValueError:
        arquivo_relativo = str(caminho)
    resultado = {
        "arquivo": arquivo_relativo,
        "peso_mb": round(caminho.stat().st_size / (1024 * 1024), 2),
        "triangulos": triangulos,
        "vertices": vertices,
        "caixa": caixa,
        "altura_m": caixa[1] if caixa else 0,
        "ossos": len(ossos),
        "ossos_nomes": ossos,
        # O Godot referencia os ossos por nome; a ordem pode mudar depois
        # de uma reexportacao no Blender. O contrato exige os 65 nomes.
        "contrato_ok": sorted(ossos) == sorted(contrato.get("ossos", [])),
        "ordem_ok": ossos == contrato.get("ossos", []),
        "malhas_skinnadas": malhas_skinnadas,
        "materiais": len(materiais),
        "texturas": len(imagens),
        "imagens": imagens,
        "animacoes": [str(a.get("name", "")) for a in js.get("animations", [])],
        "escala_armature": escala_armature,
    }
    if referencia is not None:
        resultado["rest_pose_vs_referencia"] = comparar_pose(referencia, pose_repouso(js))
    return resultado


def avaliar(item: dict, eh_corpo: bool) -> list[str]:
    problemas = []
    if eh_corpo:
        if not item["contrato_ok"]:
            problemas.append("lista/ordem de ossos fora do contrato")
        if not item["malhas_skinnadas"]:
            problemas.append("nenhuma malha skinnada")
        if item["triangulos"] <= 0:
            problemas.append("sem triangulos")
        if item["altura_m"] < 0.5:
            problemas.append("altura suspeita")
    return problemas


def imprimir_tabela(itens: list[dict]) -> str:
    linhas = [
        "| Modelo | Tris | Vertices | Ossos | Materiais | Texturas | Altura (m) | Peso (MB) | Status |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---|",
    ]
    for item in itens:
        status = "OK" if not item["problemas"] else "ATENCAO"
        linhas.append(
            f"| {item['rotulo']} | {item['triangulos']} | {item['vertices']} | "
            f"{item['ossos']} | {item['materiais']} | {item['texturas']} | "
            f"{item['altura_m']:.2f} | {item['peso_mb']:.2f} | {status} |"
        )
    return "\n".join(linhas)


def gerar_markdown(itens: list[dict], animacoes: list[str]) -> str:
    linhas = [
        "# Relatorio de personagens e rig",
        "",
        "Gerado por `tools/validar_personagens.py`.",
        "",
        "## Resumo",
        "",
        imprimir_tabela(itens),
        "",
        "## Detalhes",
        "",
    ]
    for item in itens:
        linhas.extend([
            f"### {item['rotulo']}",
            "",
            f"- Arquivo: `{item['arquivo']}`",
            f"- Triangulos: {item['triangulos']}",
            f"- Vertices: {item['vertices']}",
            f"- Caixa (X, Y, Z): {item['caixa']}",
            f"- Ossos: {item['ossos']} ({'contrato OK' if item['contrato_ok'] else 'FORA DO CONTRATO'}; "
            f"{'ordem OK' if item.get('ordem_ok') else 'ordem diferente'})",
            f"- Malhas skinnadas: {', '.join(item['malhas_skinnadas']) or 'nenhuma'}",
            f"- Materiais: {item['materiais']} | Texturas: {item['texturas']}",
            f"- Animacoes: {len(item['animacoes'])}",
            f"- Peso: {item['peso_mb']} MB",
        ])
        pose = item.get("rest_pose_vs_referencia", {})
        if pose.get("ossos_comparados"):
            linhas.append(
                f"- Rest pose vs referencia: media {pose['angulo_medio_graus']}°, "
                f"maxima {pose['angulo_maximo_graus']}°, "
                f"translacao maxima {pose['translacao_maxima_m']} m, "
                f"{pose['ossos_acima_de_10_graus']} ossos acima de 10°"
            )
        if item["imagens"]:
            tamanhos = ", ".join(
                f"{img['nome'] or 'textura'} {img['tamanho'][0]}x{img['tamanho'][1]}"
                for img in item["imagens"] if img["tamanho"]
            )
            linhas.append(f"- Texturas: {tamanhos}")
        if item["problemas"]:
            linhas.append(f"- Problemas: {'; '.join(item['problemas'])}")
        linhas.append("")
    linhas.extend([
        "## Animacoes da UAL",
        "",
        f"Total: {len(animacoes)}",
        "",
        ", ".join(f"`{nome}`" for nome in animacoes),
        "",
    ])
    return "\n".join(linhas)


def main() -> int:
    parser = argparse.ArgumentParser(description="Valida personagens e o contrato de esqueleto.")
    parser.add_argument("--contrato", default=str(CONTRATO_PADRAO))
    parser.add_argument("--json", default="")
    parser.add_argument("--markdown", default="")
    parser.add_argument("--modelo", action="append", default=[],
                        help="Caminho extra de modelo para validar (pode repetir).")
    args = parser.parse_args()

    contrato = json.loads(Path(args.contrato).read_text(encoding="utf-8"))
    referencia = pose_repouso(carregar_gltf(RAIZ / REFERENCIA_PADRAO)[0])

    entradas = [(raca, genero, caminho, True) for raca, genero, caminho in MODELOS_PADRAO]
    for caminho in args.modelo:
        entradas.append(("extra", "", caminho, True))
    entradas.append(("UAL", "", ANIMACOES_PADRAO, False))

    itens = []
    for raca, genero, caminho, eh_corpo in entradas:
        alvo = RAIZ / caminho
        rotulo = f"{raca} {genero}".strip()
        if not alvo.exists():
            itens.append({
                "rotulo": rotulo, "arquivo": caminho, "triangulos": 0, "vertices": 0,
                "caixa": [0, 0, 0], "altura_m": 0, "ossos": 0, "contrato_ok": False,
                "malhas_skinnadas": [], "materiais": 0, "texturas": 0, "imagens": [],
                "animacoes": [], "peso_mb": 0, "problemas": ["arquivo nao encontrado"],
            })
            continue
        try:
            item = estatisticas(alvo, contrato, referencia if eh_corpo else None)
        except Exception as erro:  # noqa: BLE001 - relatorio precisa continuar
            itens.append({
                "rotulo": rotulo, "arquivo": caminho, "triangulos": 0, "vertices": 0,
                "caixa": [0, 0, 0], "altura_m": 0, "ossos": 0, "contrato_ok": False,
                "malhas_skinnadas": [], "materiais": 0, "texturas": 0, "imagens": [],
                "animacoes": [], "peso_mb": 0, "problemas": [f"erro: {erro}"],
            })
            continue
        item["rotulo"] = rotulo
        item["problemas"] = avaliar(item, eh_corpo)
        itens.append(item)

    animacoes = next((i["animacoes"] for i in itens if i["rotulo"] == "UAL"), [])
    markdown = gerar_markdown(itens, animacoes)
    print(markdown)

    if args.json:
        destino = Path(args.json)
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.write_text(json.dumps({
            "contrato": contrato,
            "modelos": itens,
            "animacoes_ual": animacoes,
        }, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"\nJSON salvo em {destino}")
    if args.markdown:
        destino = Path(args.markdown)
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.write_text(markdown + "\n", encoding="utf-8")
        print(f"Markdown salvo em {destino}")

    falhas = sum(1 for item in itens if item["problemas"])
    print(f"\nRESULTADO: {len(itens) - falhas}/{len(itens)} modelo(s) OK, {falhas} com problema(s).")
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
