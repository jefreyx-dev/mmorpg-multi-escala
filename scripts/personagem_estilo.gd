# Estilo visual dos personagens (referencia cartoon).
#
# Troca os materiais PBR do Quaternius pelo cel-shading de personagem,
# mantendo a textura base (rosto, roupa, cabelo) e aplicando o contorno
# como next_pass. A paleta por raca define a cor da sombra, da luz e do
# rim light, que e o que da o look saturado da referencia.
#
# Uso:
#   PersonagemEstilo.aplicar(modelo, "orc", 1.0)
#   PersonagemEstilo.aplicar(modelo, "fada", 0.55, Color(1, 0.8, 0.9), true)
#
# O modelo continua com o esqueleto e o AnimationPlayer originais; este
# script so mexe nos materiais das MeshInstance3D.
extends RefCounted

const Cfg = preload("res://data/game_config.gd")
const SHADER_PERSONAGEM = preload("res://shaders/cel_personagem.gdshader")
const SHADER_CONTORNO = preload("res://shaders/cel_outline.gdshader")

const COR_CONTORNO := Color("1a1020")
const LARGURA_CONTORNO := 0.028
const BANDAS := 3.0
const SUAVIDADE := 0.18
const SATURACAO := 1.25
const FORCA_SOMBRA := 0.45
const FORCA_LUZ := 0.12
const FORCA_RIM := 0.45

# Uma entrada por raca. "pele" e usada como fallback quando a superficie
# nao tem textura nem cor; "sombra", "luz" e "rim" entram no shader.
static var PALETA: Dictionary = {
	"humanos": {
		"pele": Color("f2b48c"), "sombra": Color("6b4a7a"),
		"luz": Color("fff0d6"), "rim": Color("ffe2b0"), "roupa": Color("3b6fd4"),
	},
	"orcs": {
		"pele": Color("6fae4a"), "sombra": Color("2e5a3a"),
		"luz": Color("f2e6b8"), "rim": Color("f2c14e"), "roupa": Color("b84a3a"),
	},
	"elfos": {
		"pele": Color("e8c9a8"), "sombra": Color("5a4a8a"),
		"luz": Color("eef8ff"), "rim": Color("d8f0ff"), "roupa": Color("4aa8a0"),
	},
	"druidas": {
		"pele": Color("c99a6b"), "sombra": Color("3a4a5a"),
		"luz": Color("f0f0c8"), "rim": Color("d8e8a8"), "roupa": Color("5a7a3a"),
	},
	"magos": {
		"pele": Color("d9b08c"), "sombra": Color("3a2a6a"),
		"luz": Color("f0e8ff"), "rim": Color("e8d8ff"), "roupa": Color("6a4ac0"),
	},
	"anoes": {
		"pele": Color("d98a5a"), "sombra": Color("5a3a2a"),
		"luz": Color("ffe8c0"), "rim": Color("ffd28a"), "roupa": Color("8a5a2b"),
	},
	"sereias": {
		"pele": Color("7fd8d8"), "sombra": Color("1a5a7a"),
		"luz": Color("e8ffff"), "rim": Color("d8ffff"), "roupa": Color("1fa8b8"),
	},
	"fadas": {
		"pele": Color("f2c9e8"), "sombra": Color("6a3a8a"),
		"luz": Color("fff8e0"), "rim": Color("fff2a8"), "roupa": Color("b86ae8"),
	},
	"povo_lagarto": {
		"pele": Color("8ab84a"), "sombra": Color("2e5a3a"),
		"luz": Color("f2f0c0"), "rim": Color("f2e6a8"), "roupa": Color("e87a3a"),
	},
}

# Cache por raca + textura + cor + escala. Evita criar centenas de
# ShaderMaterial iguais ao instanciar varios NPCs.
static var _cache: Dictionary = {}


static func dados_raca(raca_id: String) -> Dictionary:
	return PALETA.get(raca_id, PALETA["humanos"]) as Dictionary


static func cor_raca(raca_id: String, chave: String = "pele") -> Color:
	var dados := dados_raca(raca_id)
	return dados.get(chave, Color.WHITE) as Color


# Aplica o estilo em todas as MeshInstance3D do modelo. Devolve o numero
# de superficies alteradas (0 se nao houver malha).
static func aplicar(no: Node, raca_id: String, escala: float = 1.0,
		tom: Color = Color.WHITE, tingir: bool = false) -> int:
	if no == null:
		return 0
	var dados := dados_raca(raca_id)
	return _aplicar_no(no, raca_id, dados, maxf(0.01, escala), tom, tingir)


static func _aplicar_no(no: Node, raca_id: String, dados: Dictionary,
		escala: float, tom: Color, tingir: bool) -> int:
	var total := 0
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			for indice in malha.mesh.get_surface_count():
				var original := malha.get_active_material(indice)
				var textura: Texture2D = null
				var cor := Color.WHITE
				if original is BaseMaterial3D:
					var base := original as BaseMaterial3D
					textura = base.albedo_texture
					cor = base.albedo_color
				elif original is ShaderMaterial:
					var shader_original := original as ShaderMaterial
					var valor_textura: Variant = shader_original.get_shader_parameter("textura")
					if valor_textura is Texture2D:
						textura = valor_textura as Texture2D
					var valor_cor: Variant = shader_original.get_shader_parameter("albedo")
					if valor_cor is Color:
						cor = valor_cor as Color
				if cor == Color.WHITE and textura == null:
					cor = dados.get("pele", Color.WHITE) as Color
				if tingir:
					cor = Color(cor.r * tom.r, cor.g * tom.g, cor.b * tom.b, 1.0)
				malha.set_surface_override_material(
					indice, _material(raca_id, dados, textura, cor, escala)
				)
				total += 1
	for filho in no.get_children():
		total += _aplicar_no(filho, raca_id, dados, escala, tom, tingir)
	return total


static func _material(raca_id: String, dados: Dictionary, textura: Texture2D,
		cor: Color, escala: float) -> ShaderMaterial:
	var chave_textura := "sem"
	if textura != null:
		chave_textura = str(textura.get_instance_id())
	var chave := "%s|%s|%s|%.3f" % [raca_id, chave_textura, cor.to_html(), escala]
	if _cache.has(chave):
		return _cache[chave] as ShaderMaterial

	var material := ShaderMaterial.new()
	material.shader = SHADER_PERSONAGEM
	material.set_shader_parameter("albedo", cor)
	material.set_shader_parameter("usar_textura", textura != null)
	if textura != null:
		material.set_shader_parameter("textura", textura)
	material.set_shader_parameter("bandas", BANDAS)
	material.set_shader_parameter("suavidade", SUAVIDADE)
	material.set_shader_parameter("saturacao", SATURACAO)
	material.set_shader_parameter("cor_sombra", dados.get("sombra", Color("6b4a7a")))
	material.set_shader_parameter("forca_sombra", FORCA_SOMBRA)
	material.set_shader_parameter("cor_luz", dados.get("luz", Color("fff0d6")))
	material.set_shader_parameter("forca_luz", FORCA_LUZ)
	material.set_shader_parameter("cor_rim", dados.get("rim", Color("ffe2b0")))
	material.set_shader_parameter("forca_rim", FORCA_RIM)

	var contorno := ShaderMaterial.new()
	contorno.shader = SHADER_CONTORNO
	contorno.set_shader_parameter("largura", LARGURA_CONTORNO / escala)
	contorno.set_shader_parameter("cor_contorno", COR_CONTORNO)
	material.next_pass = contorno

	_cache[chave] = material
	return material
