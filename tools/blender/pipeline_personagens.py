#!/usr/bin/env python3
"""Pipeline Blender dos personagens.

Importa um GLB/FBX, valida o contrato de esqueleto, opcionalmente gera um
LOD por decimacao e exporta um GLB limpo (malha + armature, sem animacao).

Uso (dentro do Blender):
    blender --background --python tools/blender/pipeline_personagens.py -- \
        --entrada "caminho/elfo_masculino.glb" \
        --saida "saida/elfo_masculino_LOD1.glb" \
        --lod 1

Opcoes:
    --entrada   arquivo .glb, .gltf ou .fbx
    --saida     arquivo .glb de destino
    --lod       0 (original), 1 (medio) ou 2 (leve)
    --ratio     forca do decimate (0.0-1.0); se vazio, usa a tabela por LOD
    --escala    multiplica a escala final (ex.: 0.85 para anao)
    --validar   so valida, nao exporta
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

import bpy

RAIZ = Path(__file__).resolve().parents[2]
CONTRATO = RAIZ / "data" / "contrato_esqueleto.json"

RATIO_POR_LOD = {0: 1.0, 1: 0.45, 2: 0.18}


def argumentos() -> argparse.Namespace:
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    else:
        argv = []
    parser = argparse.ArgumentParser(description="Pipeline Blender dos personagens.")
    parser.add_argument("--entrada", required=True)
    parser.add_argument("--saida", default="")
    parser.add_argument("--lod", type=int, choices=[0, 1, 2], default=0)
    parser.add_argument("--ratio", type=float, default=0.0)
    parser.add_argument("--escala", type=float, default=1.0)
    parser.add_argument("--validar", action="store_true")
    return parser.parse_args(argv)


def limpar_cena() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def importar(caminho: Path) -> None:
    sufixo = caminho.suffix.lower()
    if sufixo in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=str(caminho))
    elif sufixo == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(caminho), automatic_bone_orientation=True)
    else:
        raise ValueError(f"formato nao suportado: {sufixo}")


def armaduras() -> list[bpy.types.Object]:
    return [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]


def malhas() -> list[bpy.types.Object]:
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def validar_contrato() -> tuple[bool, list[str]]:
    contrato = json.loads(CONTRATO.read_text(encoding="utf-8"))
    esperados = contrato["ossos"]
    problemas: list[str] = []
    armatures = armaduras()
    if len(armatures) != 1:
        problemas.append(f"esperava 1 armature, encontrei {len(armatures)}")
        return False, problemas
    armature = armatures[0]
    nomes = [osso.name for osso in armature.data.bones]
    if len(nomes) != len(esperados):
        problemas.append(f"esperava {len(esperados)} ossos, encontrei {len(nomes)}")
    faltando = [nome for nome in esperados if nome not in nomes]
    extras = [nome for nome in nomes if nome not in esperados]
    if faltando:
        problemas.append(f"ossos faltando: {', '.join(faltando[:10])}")
    if extras:
        problemas.append(f"ossos extras: {', '.join(extras[:10])}")
    return not problemas, problemas


def aplicar_escala(escala: float) -> None:
    if abs(escala - 1.0) < 1e-5:
        return
    for obj in bpy.context.scene.objects:
        if obj.parent is None:
            obj.scale = (obj.scale.x * escala, obj.scale.y * escala, obj.scale.z * escala)


def remover_shape_keys() -> None:
    # O Decimate nao pode ser aplicado em malha com shape keys. Os corpos
    # do Quaternius trazem blendshapes faciais; para LOD1/LOD2 elas nao
    # sao necessarias, entao removemos antes de decimar.
    for obj in malhas():
        if obj.data.shape_keys is None:
            continue
        obj.shape_key_clear()


def gerar_lod(ratio: float) -> None:
    if ratio >= 0.999:
        return
    remover_shape_keys()
    for obj in malhas():
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        modificador = obj.modifiers.new(name="LOD_Decimate", type="DECIMATE")
        modificador.decimate_type = "COLLAPSE"
        modificador.ratio = max(0.01, min(1.0, ratio))
        modificador.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=modificador.name)
        obj.select_set(False)


def contar_triangulos() -> int:
    total = 0
    for obj in malhas():
        malha = obj.data
        malha.calc_loop_triangles()
        total += len(malha.loop_triangles)
    return total


def exportar(saida: Path) -> None:
    saida.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(saida),
        export_format="GLB",
        export_apply=True,
        export_animations=False,
        export_skins=True,
        export_yup=True,
        use_selection=False,
    )


def main() -> int:
    args = argumentos()
    entrada = Path(args.entrada)
    if not entrada.exists():
        print(f"ERRO: entrada nao encontrada: {entrada}")
        return 1

    limpar_cena()
    importar(entrada)
    aplicar_escala(args.escala)

    ok, problemas = validar_contrato()
    print("CONTRATO:", "OK" if ok else "FALHOU")
    for problema in problemas:
        print(" -", problema)

    antes = contar_triangulos()
    ratio = args.ratio if args.ratio > 0.0 else RATIO_POR_LOD.get(args.lod, 1.0)
    if not args.validar:
        gerar_lod(ratio)
    depois = contar_triangulos()
    print(f"TRIANGULOS: {antes} -> {depois} (ratio {ratio:.2f}, LOD {args.lod})")

    if args.validar:
        return 0 if ok else 1
    if not args.saida:
        print("ERRO: --saida e obrigatorio quando nao usa --validar")
        return 1
    exportar(Path(args.saida))
    print(f"EXPORTADO: {args.saida}")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
