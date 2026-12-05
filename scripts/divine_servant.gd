# Servo divino (Marco 25A).
# NPC criado pela árvore dos deuses. Fica perto da base do Deus, anda em
# círculos curtos e exibe o bônus de farm e forja que concede ao reino.
extends Node3D

const Estilo = preload("res://scripts/visual_style.gd")

var servo_id := ""
var nome := "Servo Divino"
var bonus_farm := 0.0
var bonus_forja := 0.0
var cor := Color("d9b45a")

var _indice := 0
var _fase := 0.0
var _origem := Vector3.ZERO
var _corpo: Node3D
var _rotulo: Label3D
var _aura: MeshInstance3D


func configurar(dados: Dictionary, indice: int) -> void:
	servo_id = str(dados.get("id", ""))
	nome = str(dados.get("nome", "Servo Divino"))
	bonus_farm = float(dados.get("bonus_farm", 0.0))
	bonus_forja = float(dados.get("bonus_forja", 0.0))
	_indice = indice
	_fase = float(indice) * 1.3


func _ready() -> void:
	_origem = position
	_construir_visual()
	_construir_rotulo()


func _process(delta: float) -> void:
	_fase += delta
	var angulo := _fase * 0.6 + float(_indice) * 2.1
	position = _origem + Vector3(cos(angulo) * 0.35, 0.0, sin(angulo) * 0.35)
	if _corpo != null:
		_corpo.rotation.y = angulo + PI * 0.5
		_corpo.position.y = absf(sin(_fase * 2.4)) * 0.04
	if _aura != null:
		_aura.rotation.y += delta * 1.2
		_aura.position.y = 2.1 + sin(_fase * 2.0) * 0.06


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _construir_visual() -> void:
	_corpo = Node3D.new()
	add_child(_corpo)
	var pele := Color("e8c39e")
	# Túnica longa na cor do Deus e coroa dourada.
	Estilo.cone(_corpo, 0.42, 1.05, cor, Vector3(0.0, 0.52, 0.0), Vector3.ZERO, 8)
	Estilo.esfera(_corpo, 0.20, pele, Vector3(0.0, 1.22, 0.0), 8, 5)
	Estilo.cilindro(_corpo, 0.075, 0.42, pele, Vector3(-0.28, 0.92, 0.0),
		Vector3(0.0, 0.0, deg_to_rad(20.0)), 5)
	Estilo.cilindro(_corpo, 0.075, 0.42, pele, Vector3(0.28, 0.92, 0.0),
		Vector3(0.0, 0.0, deg_to_rad(-20.0)), 5)
	Estilo.cilindro(_corpo, 0.18, 0.06, Color("ffd23f"), Vector3(0.0, 1.42, 0.0),
		Vector3.ZERO, 8)
	# Aura flutuante acima da cabeça.
	_aura = Estilo.esfera(self, 0.14, Color("ffd23f"), Vector3(0.0, 2.1, 0.0), 8, 5)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 32
	_rotulo.outline_size = 8
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 2.55, 0.0)
	_rotulo.text = "%s\nFarm +%d%%  Forja +%d%%" % [
		nome, roundi(bonus_farm * 100.0), roundi(bonus_forja * 100.0)
	]
	add_child(_rotulo)
