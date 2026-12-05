# NPC da cidade (Marco 16).
# Segue o padrão de city.gd / farm_node.gd: Node3D com configurar(),
# rótulo flutuante e definir_rotulo_visivel(). A interação (E) e o painel
# de diálogo/missões vivem no main.gd.
extends Node3D

const Cfg = preload("res://data/game_config.gd")
const Estilo = preload("res://scripts/visual_style.gd")

var npc_id := ""
var nome_npc := "NPC"
var cargo := "Morador"
var raca := "humanos"
var cidade_id := ""
var saudacao := ""
var dialogo := ""
var missoes: Array = []
var cor := Color("b8a88a")

var _rotulo: Label3D


func configurar(dados: Dictionary) -> void:
	npc_id = str(dados.get("id", ""))
	nome_npc = str(dados.get("nome", "NPC"))
	cargo = str(dados.get("cargo", "Morador"))
	raca = str(dados.get("raca", "humanos"))
	cidade_id = str(dados.get("cidade_id", ""))
	saudacao = str(dados.get("saudacao", ""))
	dialogo = str(dados.get("dialogo", ""))
	missoes = (dados.get("missoes", []) as Array).duplicate()
	var texto_cor := str(dados.get("cor", "b8a88a"))
	if Color.html_is_valid(texto_cor):
		cor = Color(texto_cor)


func _ready() -> void:
	_construir_visual()
	_construir_rotulo()


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _construir_visual() -> void:
	# Humanóide low-poly (Marco 18): caixas e esfera com cel-shading.
	# Nada de CapsuleMesh — a base continua sendo um disco fino no chão.
	var visual := Node3D.new()
	visual.name = "VisualNPC"
	add_child(visual)

	var roupa := cor
	var escuro := cor.darkened(0.18)
	# Pernas e torso.
	Estilo.caixa(visual, Vector3(0.20, 0.56, 0.24), escuro, Vector3(-0.14, 0.28, 0.0))
	Estilo.caixa(visual, Vector3(0.20, 0.56, 0.24), escuro, Vector3(0.14, 0.28, 0.0))
	Estilo.caixa(visual, Vector3(0.58, 0.62, 0.34), roupa, Vector3(0.0, 0.87, 0.0))
	# Braços.
	Estilo.caixa(visual, Vector3(0.15, 0.52, 0.18), escuro, Vector3(-0.36, 0.86, 0.0))
	Estilo.caixa(visual, Vector3(0.15, 0.52, 0.18), escuro, Vector3(0.36, 0.86, 0.0))
	# Cabeça e cabelo.
	Estilo.esfera(visual, 0.25, cor.lightened(0.28), Vector3(0.0, 1.42, 0.0))
	Estilo.caixa(visual, Vector3(0.44, 0.12, 0.38), escuro, Vector3(0.0, 1.63, 0.02))

	# Base discreta no chão, para o NPC não parecer flutuando.
	var base := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.55
	disco.bottom_radius = 0.55
	disco.height = 0.05
	disco.radial_segments = 16
	disco.rings = 1
	base.mesh = disco
	base.material_override = Cfg.criar_material(Estilo.cor("npc_base"))
	base.position.y = 0.025
	add_child(base)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 42
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 2.25, 0.0)
	_rotulo.text = "%s\n%s — E: conversar" % [nome_npc, cargo]
	add_child(_rotulo)
