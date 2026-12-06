"""Utilitarios de kitbash dos personagens (Blender 5.x).

Reune o que os geradores de raca precisam: limpar/importar, deformar malha
e esqueleto com o mesmo campo de proporcoes, criar malhas low-poly (loft,
elipsoide, folha), dar pesos e exportar GLB otimizado.
"""

from __future__ import annotations

import math

import bmesh
import bpy
from mathutils import Matrix, Vector


# --- Cena e arquivos ---------------------------------------------------


def limpar_cena() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def importar(caminho) -> None:
    caminho = str(caminho)
    if caminho.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=caminho, automatic_bone_orientation=True)
    else:
        bpy.ops.import_scene.gltf(filepath=caminho)


def achar_armature():
    for obj in bpy.context.scene.objects:
        if obj.type == "ARMATURE":
            return obj
    return None


def malhas() -> list:
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]


def remover_shape_keys() -> None:
    for obj in malhas():
        if obj.data.shape_keys is not None:
            obj.shape_key_clear()


def remover_malhas_com(termos) -> list:
    """Remove malhas cujo nome contem algum dos termos (ex.: 'horns')."""
    removidas = []
    for obj in list(malhas()):
        nome = obj.name.lower()
        if any(str(t).lower() in nome for t in termos):
            removidas.append(obj.name)
            bpy.data.objects.remove(obj, do_unlink=True)
    return removidas


# --- Campo de proporcoes ----------------------------------------------


def suave(a: float, b: float, x: float) -> float:
    """Smoothstep entre a e b."""
    if a == b:
        return 1.0 if x >= b else 0.0
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)


class Corpo:
    """Campo continuo aplicado a malha E ao esqueleto.

    - escala: multiplica tudo no fim (1.0 = altura original);
    - pernas: comprime o eixo Z abaixo do quadril (1.0 = sem mudanca);
    - largura/profundidade: engrossa o tronco em X/Y, com mascara que
      preserva o comprimento dos bracos em T-pose;
    - cabeca: cresce a cabeca em torno da base do osso Head;
    - quadril_z / ombro_z / pescoco_z: ancoras lidas do esqueleto base.
    """

    def __init__(self, escala: float = 1.0, pernas: float = 1.0,
                 largura: float = 1.0, profundidade: float = 1.0,
                 cabeca: float = 1.0, quadril_z: float = 0.958,
                 ombro_z: float = 1.42, pescoco_z: float = 1.6):
        self.escala = escala
        self.pernas = pernas
        self.largura = max(0.3, largura)
        self.profundidade = max(0.3, profundidade)
        self.cabeca = max(0.5, cabeca)
        self.quadril_z = quadril_z
        self.ombro_z = ombro_z
        self.pescoco_z = pescoco_z

    def base(self, p: Vector) -> Vector:
        x, y, z = p.x, p.y, p.z

        # 1. pernas mais curtas: abaixo do quadril comprime; acima desloca
        #    para manter a continuidade (o quadril desce junto).
        if abs(self.pernas - 1.0) > 1e-6:
            if z < self.quadril_z:
                z = z * self.pernas
            else:
                z = self.quadril_z * self.pernas + (z - self.quadril_z)

        # 2. largura do tronco, com falloff no pescoco.
        f = 1.0 - suave(self.ombro_z, self.pescoco_z + 0.02, z)
        f = 0.55 + 0.45 * f
        larg = 1.0 + (self.largura - 1.0) * f
        prof = 1.0 + (self.profundidade - 1.0) * f

        # Mascara de X: nos bracos (T-pose, |x| grande) a largura nao deve
        # esticar o comprimento do braco. So atua na faixa dos ombros.
        faixa = suave(self.ombro_z - 0.22, self.ombro_z - 0.04, z) * \
            (1.0 - suave(self.ombro_z + 0.08, self.ombro_z + 0.20, z))
        mascara_x = 1.0 - faixa * (1.0 - max(0.0, min(1.0, 1.0 - (abs(x) - 0.13) / 0.16)))
        x *= 1.0 + (larg - 1.0) * mascara_x
        y *= prof

        return Vector((x * self.escala, y * self.escala, z * self.escala))

    def __call__(self, p: Vector) -> Vector:
        q = self.base(p)
        if abs(self.cabeca - 1.0) > 1e-6:
            pivo = self.base(Vector((0.0, 0.0, self.pescoco_z)))
            t = suave(self.pescoco_z - 0.07, self.pescoco_z, p.z)
            k = 1.0 + (self.cabeca - 1.0) * t
            q = pivo + (q - pivo) * k
        return q


def deformar(corpo: Corpo) -> None:
    """Aplica o campo nas malhas e nos ossos (mesmo espaco de mundo)."""
    for obj in malhas():
        matriz = obj.matrix_world.copy()
        inversa = matriz.inverted()
        for vertice in obj.data.vertices:
            vertice.co = inversa @ corpo(matriz @ vertice.co)

    arm = achar_armature()
    if arm is None:
        return
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    matriz = arm.matrix_world.copy()
    inversa = matriz.inverted()
    for osso in arm.data.edit_bones:
        osso.head = inversa @ corpo(matriz @ osso.head)
        osso.tail = inversa @ corpo(matriz @ osso.tail)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()


# --- Ossos -------------------------------------------------------------


def osso_head(arm, nome: str) -> Vector:
    return arm.matrix_world @ arm.data.bones[nome].head_local


def osso_tail(arm, nome: str) -> Vector:
    return arm.matrix_world @ arm.data.bones[nome].tail_local


def adicionar_osso(arm, nome: str, pai: str, head: Vector, tail: Vector):
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    if nome in arm.data.edit_bones:
        bpy.ops.object.mode_set(mode="OBJECT")
        return arm.data.bones[nome]
    novo = arm.data.edit_bones.new(nome)
    novo.head = head
    novo.tail = tail
    novo.parent = arm.data.edit_bones[pai]
    novo.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()
    return arm.data.bones[nome]


# --- Materiais e malhas ------------------------------------------------


def criar_material(nome: str, cor, brilho: float = 0.0):
    material = bpy.data.materials.new(nome)
    material.use_nodes = True
    nos = material.node_tree.nodes
    bsdf = next((n for n in nos if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (cor[0], cor[1], cor[2], 1.0)
        bsdf.inputs["Roughness"].default_value = 0.92
        bsdf.inputs["Metallic"].default_value = 0.0
        if brilho > 0.0:
            emissao = bsdf.inputs.get("Emission Color")
            if emissao is not None:
                emissao.default_value = (cor[0], cor[1], cor[2], 1.0)
                forca = bsdf.inputs.get("Emission Strength")
                if forca is not None:
                    forca.default_value = brilho
    return material


def _objeto(nome: str, verts, faces, cor, material=None, suave_face=False):
    malha = bpy.data.meshes.new(nome)
    malha.from_pydata([tuple(v) for v in verts], [], faces)
    malha.update()
    for poligono in malha.polygons:
        poligono.use_smooth = suave_face
    obj = bpy.data.objects.new(nome, malha)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material or criar_material("MAT_" + nome, cor))
    return obj


def criar_loft(nome: str, secoes, cor, lados: int = 10,
               topo: bool = True, base: bool = True, material=None):
    """Tubo por aneis. secoes = [(centro, raio_x, raio_y), ...]."""
    verts = []
    faces = []
    aneis = []
    for centro, rx, ry in secoes:
        centro = Vector(centro)
        anel = []
        for i in range(lados):
            angulo = 2.0 * math.pi * i / lados
            anel.append(len(verts))
            verts.append(Vector((centro.x + rx * math.cos(angulo),
                                 centro.y + ry * math.sin(angulo),
                                 centro.z)))
        aneis.append(anel)
    for a, b in zip(aneis, aneis[1:]):
        for i in range(lados):
            j = (i + 1) % lados
            faces.append((a[i], a[j], b[j], b[i]))
    if base and aneis:
        centro = Vector(secoes[0][0])
        indice = len(verts)
        verts.append(centro)
        for i in range(lados):
            j = (i + 1) % lados
            faces.append((indice, aneis[0][j], aneis[0][i]))
    if topo and aneis:
        centro = Vector(secoes[-1][0])
        indice = len(verts)
        verts.append(centro)
        for i in range(lados):
            j = (i + 1) % lados
            faces.append((indice, aneis[-1][i], aneis[-1][j]))
    return _objeto(nome, verts, faces, cor, material)


def criar_elipsoide(nome: str, centro, raios, cor, lados: int = 12,
                    aneis: int = 6, material=None):
    centro = Vector(centro)
    rx, ry, rz = raios
    verts = []
    faces = []
    linhas = []
    for k in range(1, aneis):
        phi = math.pi * k / aneis
        z = math.cos(phi)
        r = math.sin(phi)
        linha = []
        for i in range(lados):
            angulo = 2.0 * math.pi * i / lados
            linha.append(len(verts))
            verts.append(Vector((centro.x + rx * r * math.cos(angulo),
                                 centro.y + ry * r * math.sin(angulo),
                                 centro.z + rz * z)))
        linhas.append(linha)
    topo = len(verts)
    verts.append(Vector((centro.x, centro.y, centro.z + rz)))
    base = len(verts)
    verts.append(Vector((centro.x, centro.y, centro.z - rz)))
    for i in range(lados):
        j = (i + 1) % lados
        faces.append((topo, linhas[0][j], linhas[0][i]))
        faces.append((base, linhas[-1][i], linhas[-1][j]))
    for a, b in zip(linhas, linhas[1:]):
        for i in range(lados):
            j = (i + 1) % lados
            faces.append((a[i], a[j], b[j], b[i]))
    return _objeto(nome, verts, faces, cor, material)


def criar_folha(nome: str, contorno, origem, eixo_u, eixo_v, normal,
                espessura: float, cor, material=None):
    """Prisma fino a partir de um contorno 2D (u, v), usado em asas/fins."""
    origem = Vector(origem)
    u = Vector(eixo_u)
    v = Vector(eixo_v)
    n = Vector(normal).normalized() * (espessura * 0.5)
    verts = []
    for sinal in (-1.0, 1.0):
        for (a, b) in contorno:
            verts.append(origem + u * a + v * b + n * sinal)
    total = len(contorno)
    faces = []
    # leque na frente e atras
    for i in range(1, total - 1):
        faces.append((0, i, i + 1))
        faces.append((total, total + i + 1, total + i))
    for i in range(total):
        j = (i + 1) % total
        faces.append((i, j, total + j, total + i))
    return _objeto(nome, verts, faces, cor, material)


def criar_anel(nome: str, centro, raio_x, raio_y, altura, cor, lados: int = 12,
               material=None):
    centro = Vector(centro)
    return criar_loft(nome, [
        (centro + Vector((0, 0, -altura * 0.5)), raio_x, raio_y),
        (centro + Vector((0, 0, altura * 0.5)), raio_x, raio_y),
    ], cor, lados=lados, material=material)


# --- Pesos e armature --------------------------------------------------


def pesar(obj, funcao) -> None:
    """funcao(Vector) -> {osso: peso}. Normaliza e cria os grupos."""
    grupos: dict = {}
    for i, vertice in enumerate(obj.data.vertices):
        pesos = funcao(vertice.co)
        total = sum(max(0.0, p) for p in pesos.values())
        if total <= 1e-6:
            continue
        for nome, peso in pesos.items():
            if peso <= 1e-6:
                continue
            grupos.setdefault(nome, []).append((i, peso / total))
    for nome, itens in grupos.items():
        grupo = obj.vertex_groups.new(name=nome)
        for indice, peso in itens:
            grupo.add([indice], peso, "REPLACE")


def pesar_rigido(obj, osso: str) -> None:
    grupo = obj.vertex_groups.new(name=osso)
    grupo.add(list(range(len(obj.data.vertices))), 1.0, "REPLACE")


def vincular(obj, arm) -> None:
    obj.parent = arm
    modificador = obj.modifiers.new("Armature", "ARMATURE")
    modificador.object = arm


# --- Otimizacao e export ----------------------------------------------


def otimizar_materiais(tamanho: int = 1024) -> None:
    """Remove normal/roughness e reduz as texturas de base color."""
    for material in bpy.data.materials:
        if not material.use_nodes:
            continue
        arvore = material.node_tree
        bsdf = next((n for n in arvore.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is not None:
            for entrada in ("Normal", "Roughness", "Metallic", "Specular IOR Level"):
                soquete = bsdf.inputs.get(entrada)
                if soquete is None:
                    continue
                for link in list(soquete.links):
                    arvore.links.remove(link)
    for imagem in bpy.data.images:
        if imagem.size[0] > tamanho or imagem.size[1] > tamanho:
            nova = list(imagem.size)
            fator = tamanho / max(nova[0], nova[1])
            imagem.scale(max(1, int(nova[0] * fator)), max(1, int(nova[1] * fator)))


def limpar_nao_usados() -> None:
    for bloco in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for item in list(bloco):
            if item.users == 0:
                bloco.remove(item)


def exportar(caminho) -> None:
    from pathlib import Path

    destino = Path(caminho)
    destino.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.gltf(
        filepath=str(destino),
        export_format="GLB",
        export_animations=False,
        export_skins=True,
        export_yup=True,
        export_apply=False,
        use_selection=False,
    )


def contar_triangulos() -> int:
    total = 0
    for obj in malhas():
        obj.data.calc_loop_triangles()
        total += len(obj.data.loop_triangles)
    return total
