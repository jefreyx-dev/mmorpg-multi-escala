# Coletor do reino (Marco 23).
# NPC low-poly que anda devagar em volta do ponto onde foi colocado, com um
# rótulo do recurso que produz. O Deus cria estes NPCs pelo painel RTS; a
# lógica de produção vive em reino_system.gd.
extends Node3D

const Estilo = preload("res://scripts/visual_style.gd")

var tipo_id := ""
var nome := "Coletor"
var nome_recurso := ""
var producao := 0.0
var cor := Color("8a5a34")

var _indice := 0
var _fase := 0.0
var _origem := Vector3.ZERO
var _corpo: Node3D
var _rotulo: Label3D
var _icone: Node3D


func configurar(dados_tipo: Dictionary, indice: int) -> void:
	tipo_id = str(dados_tipo.get("id", ""))
	nome = str(dados_tipo.get("nome", "Coletor"))
	nome_recurso = str(dados_tipo.get("recurso", ""))
	producao = float(dados_tipo.get("producao", 0.0))
	var texto_cor := str(dados_tipo.get("cor", "8a5a34"))
	if Color.html_is_valid(texto_cor):
		cor = Color(texto_cor)
	_indice = indice
	_fase = float(indice) * 1.7


func _ready() -> void:
	_origem = position
	_construir_visual()
	_construir_rotulo()


func _process(delta: float) -> void:
	_fase += delta
	# Caminhada curta em círculo, sem sair do posto de coleta.
	var angulo := _fase * 0.8 + float(_indice) * 1.7
	position = _origem + Vector3(cos(angulo) * 0.45, 0.0, sin(angulo) * 0.45)
	if _corpo != null:
		_corpo.rotation.y = angulo + PI * 0.5
		_corpo.position.y = absf(sin(_fase * 3.0)) * 0.05
	if _icone != null:
		_icone.rotation.y += delta * 1.4
		_icone.position.y = 2.15 + sin(_fase * 2.0) * 0.05


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _construir_visual() -> void:
	_corpo = Node3D.new()
	add_child(_corpo)

	# Pernas, corpo e cabeça: um boneco simples de camponês.
	var pele := Color("e0b48a")
	Estilo.cilindro(_corpo, 0.10, 0.42, Color("4a3a2a"), Vector3(-0.12, 0.21, 0.0), Vector3.ZERO, 6)
	Estilo.cilindro(_corpo, 0.10, 0.42, Color("4a3a2a"), Vector3(0.12, 0.21, 0.0), Vector3.ZERO, 6)
	Estilo.cilindro(_corpo, 0.26, 0.62, cor, Vector3(0.0, 0.72, 0.0), Vector3.ZERO, 8)
	Estilo.esfera(_corpo, 0.20, pele, Vector3(0.0, 1.18, 0.0), 8, 5)
	Estilo.cilindro(_corpo, 0.075, 0.42, pele, Vector3(-0.30, 0.76, 0.0), Vector3(0.0, 0.0, deg_to_rad(18.0)), 5)
	Estilo.cilindro(_corpo, 0.075, 0.42, pele, Vector3(0.30, 0.76, 0.0), Vector3(0.0, 0.0, deg_to_rad(-18.0)), 5)
	# Chapéu de palha, comum a todos os coletores.
	Estilo.cilindro(_corpo, 0.30, 0.05, Color("d8c37a"), Vector3(0.0, 1.36, 0.0), Vector3.ZERO, 10)
	Estilo.cone(_corpo, 0.20, 0.18, Color("c9b05a"), Vector3(0.0, 1.48, 0.0), Vector3.ZERO, 8)

	_construir_ferramenta()

	# Ícone do recurso flutuando acima do coletor.
	_icone = Node3D.new()
	_icone.position = Vector3(0.0, 2.15, 0.0)
	add_child(_icone)
	var cor_recurso := _cor_recurso()
	Estilo.esfera(_icone, 0.12, cor_recurso, Vector3.ZERO, 8, 5)


func _construir_ferramenta() -> void:
	match tipo_id:
		"lenhador":
			Estilo.cilindro(_corpo, 0.035, 0.80, Color("7a4e2d"), Vector3(0.40, 0.86, 0.10), Vector3(0.0, 0.0, deg_to_rad(-22.0)), 5)
			Estilo.caixa(_corpo, Vector3(0.28, 0.22, 0.06), Color("b8c0c8"), Vector3(0.55, 1.10, 0.10), Vector3(0.0, 0.0, deg_to_rad(-22.0)))
		"fazendeiro":
			Estilo.cilindro(_corpo, 0.035, 0.78, Color("7a4e2d"), Vector3(0.40, 0.84, 0.10), Vector3(0.0, 0.0, deg_to_rad(-20.0)), 5)
			Estilo.caixa(_corpo, Vector3(0.20, 0.06, 0.16), Color("8d8d95"), Vector3(0.54, 0.52, 0.10))
		"garimpeiro":
			Estilo.cilindro(_corpo, 0.035, 0.78, Color("7a4e2d"), Vector3(0.40, 0.84, 0.10), Vector3(0.0, 0.0, deg_to_rad(-22.0)), 5)
			Estilo.caixa(_corpo, Vector3(0.38, 0.07, 0.07), Color("b8c0c8"), Vector3(0.55, 1.12, 0.10), Vector3(0.0, 0.0, deg_to_rad(-22.0)))
			Estilo.cone(_corpo, 0.06, 0.18, Color("d8e0e8"), Vector3(0.72, 1.18, 0.10), Vector3(0.0, 0.0, deg_to_rad(-110.0)), 4)
		"canalizador":
			Estilo.cilindro(_corpo, 0.035, 0.95, Color("5a3a25"), Vector3(0.42, 0.92, 0.10), Vector3.ZERO, 5)
			Estilo.esfera(_corpo, 0.10, Color("8ee0ff"), Vector3(0.42, 1.42, 0.10), 8, 5)
		_:
			Estilo.cilindro(_corpo, 0.035, 0.70, Color("7a4e2d"), Vector3(0.38, 0.82, 0.10), Vector3.ZERO, 5)


func _cor_recurso() -> Color:
	match nome_recurso:
		"madeira":
			return Color("8a5a34")
		"comida":
			return Color("e3c15a")
		"ouro":
			return Color("d9b45a")
		"mana":
			return Color("4fc3e8")
	return Color("d9d9d9")


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 34
	_rotulo.outline_size = 8
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 2.55, 0.0)
	_rotulo.text = "%s\n+%d %s/min" % [nome, roundi(producao), nome_recurso]
	add_child(_rotulo)
