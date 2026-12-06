"""Inspeciona um GLB/FBX de personagem e imprime a estrutura."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def argumentos() -> argparse.Namespace:
    argv = sys.argv
    argv = argv[argv.index("--") + 1:] if "--" in argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--entrada", required=True)
    return parser.parse_args(argv)


def main() -> int:
    args = argumentos()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    caminho = Path(args.entrada)
    if caminho.suffix.lower() == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(caminho), automatic_bone_orientation=True)
    else:
        bpy.ops.import_scene.gltf(filepath=str(caminho))

    print("=== OBJETOS ===")
    for obj in bpy.context.scene.objects:
        pai = obj.parent.name if obj.parent else "-"
        print(f"{obj.name} | {obj.type} | pai={pai} | loc={tuple(round(v, 3) for v in obj.location)} "
              f"| escala={tuple(round(v, 3) for v in obj.scale)}")
        if obj.type == "MESH":
            malha = obj.data
            mundo = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
            minimo = Vector((min(v.x for v in mundo), min(v.y for v in mundo), min(v.z for v in mundo)))
            maximo = Vector((max(v.x for v in mundo), max(v.y for v in mundo), max(v.z for v in mundo)))
            print(f"   verts={len(malha.vertices)} polys={len(malha.polygons)} "
                  f"groups={len(obj.vertex_groups)} shape_keys={malha.shape_keys is not None} "
                  f"uv={len(malha.uv_layers)}")
            print(f"   bbox min={tuple(round(v, 3) for v in minimo)} "
                  f"max={tuple(round(v, 3) for v in maximo)}")
            for indice, slot in enumerate(obj.material_slots):
                material = slot.material
                if material is None:
                    print(f"   mat[{indice}] = None")
                    continue
                nos = [no.type for no in material.node_tree.nodes] if material.use_nodes else []
                imagens = []
                if material.use_nodes:
                    for no in material.node_tree.nodes:
                        if no.type == "TEX_IMAGE" and no.image is not None:
                            imagens.append(f"{no.image.name}:{no.image.size[0]}x{no.image.size[1]}")
                print(f"   mat[{indice}] {material.name} nodes={nos} imgs={imagens}")
        if obj.type == "ARMATURE":
            arm = obj.data
            print(f"   ossos={len(arm.bones)}")
            for nome in ("root", "pelvis", "spine_03", "neck_01", "Head",
                         "clavicle_l", "upperarm_l", "lowerarm_l", "hand_l",
                         "thigh_l", "calf_l", "foot_l", "ball_l",
                         "thigh_r", "calf_r", "foot_r"):
                osso = arm.bones.get(nome)
                if osso is None:
                    print(f"   {nome}: AUSENTE")
                    continue
                cabeca = obj.matrix_world @ osso.head_local
                cauda = obj.matrix_world @ osso.tail_local
                print(f"   {nome}: head={tuple(round(v, 3) for v in cabeca)} "
                      f"tail={tuple(round(v, 3) for v in cauda)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
