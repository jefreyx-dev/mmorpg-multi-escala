# NPC da cidade (Marco 16).
# Segue o padrão de city.gd / farm_node.gd: Node3D com configurar(),
# rótulo flutuante e definir_rotulo_visivel(). A interação (E) e o painel
# de diálogo/missões vivem no main.gd.
extends Node3D

const Cfg = preload("res://data/game_config.gd")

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
	# Corpo em cápsula e cabeça esférica, no mesmo estilo low-poly do resto.
	var corpo := MeshInstance3D.new()
	var capsula := CapsuleMesh.new()
	capsula.radius = 0.34
	capsula.height = 1.15
	corpo.mesh = capsula
	corpo.material_override = Cfg.criar_material(cor)
	corpo.position = Vector3(0.0, 0.85, 0.0)
	add_child(corpo)

	var cabeca := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.27
	esfera.height = 0.54
	cabeca.mesh = esfera
	cabeca.material_override = Cfg.criar_material(cor.lightened(0.18))
	cabeca.position = Vector3(0.0, 1.62, 0.0)
	add_child(cabeca)

	# Base discreta no chão, para o NPC não parecer flutuando.
	var base := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.55
	disco.bottom_radius = 0.55
	disco.height = 0.05
	disco.radial_segments = 16
	disco.rings = 1
	base.mesh = disco
	base.material_override = Cfg.criar_material(Color("6b5a45"))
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
