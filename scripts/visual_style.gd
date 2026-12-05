# Estilo visual central (Marco 18).
# Paleta oficial e helpers de malha low-poly. Todo visual do jogo deve
# nascer daqui (ou de Cfg.criar_material) para manter cores e contorno
# coerentes. Os helpers criam MeshInstance3D com o material cel-shading.
extends RefCounted

const Cfg = preload("res://data/game_config.gd")

# Paleta oficial do GDD v4. Chaves em português, valores em sRGB.
static var PALETA: Dictionary = {
	# Terreno e natureza
	"grama": Color("5a9e4b"),
	"grama_escura": Color("3f7a38"),
	"terra": Color("8a6a44"),
	"areia": Color("d9c9a0"),
	"pedra": Color("8d8d95"),
	"pedra_escura": Color("5f5f68"),
	"neve": Color("eef3f7"),
	"tronco": Color("7a4e2d"),
	"folha": Color("2f6b3a"),
	"agua": Color(0.24, 0.56, 0.82, 0.78),
	"agua_profunda": Color(0.12, 0.35, 0.62, 0.92),
	# Personagens e interface
	"jogador": Color("3b6fd4"),
	"jogador_pele": Color("e8c39e"),
	"jogador_calca": Color("2c4f9e"),
	"cabelo": Color("3a2a20"),
	"destaque": Color("ffd23f"),
	"npc_base": Color("6b5a45"),
	"contorno": Color("121018"),
	"vazio": Color("d94a4a"),
	# Uma cor de roupa por raça (fallback quando o dado não traz "cor").
	"raca_humanos": Color("e0b48a"),
	"raca_orcs": Color("6f9a4a"),
	"raca_elfos": Color("cfe3b0"),
	"raca_druidas": Color("8a9a5b"),
	"raca_magos": Color("7a6fd4"),
	"raca_anoes": Color("b57a45"),
	"raca_sereias": Color("4fb7c8"),
	"raca_fadas": Color("e7a6e8"),
	"raca_povo_lagarto": Color("6f8f3f"),
}


# Devolve uma cor da paleta; se o nome não existir, devolve o padrão.
static func cor(nome: String, padrao: Color = Color.WHITE) -> Color:
	return PALETA.get(nome, padrao) as Color


# Cor de roupa sugerida para uma raça, com fallback neutro.
static func cor_raca(raca_id: String) -> Color:
	return cor("raca_%s" % raca_id, Color("b8a88a"))


# --- Helpers de malha -------------------------------------------------
# Todos adicionam a MeshInstance3D ao nó pai e a devolvem, para o chamador
# ajustar posição/escala se precisar.

static func caixa(pai: Node3D, tamanho: Vector3, cor_base: Color, pos: Vector3,
		giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return _instanciar(pai, malha, cor_base, pos, giro)


static func esfera(pai: Node3D, raio: float, cor_base: Color, pos: Vector3,
		segmentos: int = 8, aneis: int = 4) -> MeshInstance3D:
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = segmentos
	malha.rings = aneis
	return _instanciar(pai, malha, cor_base, pos)


static func cilindro(pai: Node3D, raio: float, altura: float, cor_base: Color,
		pos: Vector3, giro: Vector3 = Vector3.ZERO, lados: int = 8) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	return _instanciar(pai, malha, cor_base, pos, giro)


static func cone(pai: Node3D, raio: float, altura: float, cor_base: Color,
		pos: Vector3, giro: Vector3 = Vector3.ZERO, lados: int = 6) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.top_radius = 0.0
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	return _instanciar(pai, malha, cor_base, pos, giro)


static func _instanciar(pai: Node3D, malha: Mesh, cor_base: Color, pos: Vector3,
		giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor_base)
	instancia.position = pos
	instancia.rotation_degrees = giro
	pai.add_child(instancia)
	return instancia
