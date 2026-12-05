# Altar da Ascensão (Marco 22).
# Fica na praça da cidade inicial. No nível 100 o jogador interage com E para
# enfrentar o deus NPC da sua raça. A lógica da Ascensão vive em
# ascension_system.gd; o painel e o combate ficam no main.gd e no combat.gd.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")
const Estilo = preload("res://scripts/visual_style.gd")

var _cristal: Node3D
var _rotulo: Label3D


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_colisao()
	_construir_rotulo()


func _process(delta: float) -> void:
	if _cristal != null:
		_cristal.rotation.y += delta * 0.6
		_cristal.position.y = 1.85 + sin(Time.get_ticks_msec() * 0.0015) * 0.08


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


# Ponto que o personagem encara ao abrir o painel.
func posicao_foco() -> Vector3:
	return global_position + Vector3(0.0, 1.5, 0.0)


func _construir_visual() -> void:
	# Base de pedra em dois degraus.
	Estilo.cilindro(self, 1.25, 0.18, Color("8d8d95"), Vector3(0.0, 0.09, 0.0), Vector3.ZERO, 12)
	Estilo.cilindro(self, 0.95, 0.22, Color("6b6b73"), Vector3(0.0, 0.29, 0.0), Vector3.ZERO, 12)
	# Pedestal central.
	Estilo.caixa(self, Vector3(0.55, 1.15, 0.55), Color("7a5a3a"), Vector3(0.0, 0.97, 0.0))
	Estilo.caixa(self, Vector3(0.75, 0.12, 0.75), Color("c9a44a"), Vector3(0.0, 1.6, 0.0))

	# Quatro colunas baixas ao redor, com chamas pequenas.
	for i in 4:
		var angulo := TAU * float(i) / 4.0 + PI / 4.0
		var x := cos(angulo) * 0.95
		var z := sin(angulo) * 0.95
		Estilo.cilindro(self, 0.10, 0.75, Color("8d8d95"), Vector3(x, 0.55, z), Vector3.ZERO, 6)
		Estilo.esfera(self, 0.13, Color("ffd23f"), Vector3(x, 1.0, z))

	# Cristal flutuante: gira e sobe/desce devagar.
	_cristal = Node3D.new()
	_cristal.position = Vector3(0.0, 1.85, 0.0)
	add_child(_cristal)
	Estilo.esfera(_cristal, 0.30, Color("ffe08a"), Vector3.ZERO, 10, 6)
	Estilo.esfera(_cristal, 0.16, Color("fff6d0"), Vector3.ZERO, 10, 6)
	# Pequenos raios em volta do cristal.
	for i in 4:
		var angulo := TAU * float(i) / 4.0
		Estilo.caixa(
			_cristal, Vector3(0.06, 0.06, 0.42), Color("ffd23f"),
			Vector3(cos(angulo) * 0.42, 0.0, sin(angulo) * 0.42),
			Vector3(0.0, angulo, 0.0)
		)

	# Livro/placa na frente do pedestal.
	Estilo.caixa(self, Vector3(0.8, 0.08, 0.5), Color("f1e6c8"), Vector3(0.0, 0.62, 0.55))
	Estilo.caixa(self, Vector3(0.3, 0.03, 0.4), Color("d9c9a0"), Vector3(-0.2, 0.67, 0.55))
	Estilo.caixa(self, Vector3(0.3, 0.03, 0.4), Color("d9c9a0"), Vector3(0.2, 0.67, 0.55))


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(2.2, 2.0, 2.2)
	colisao.shape = forma
	colisao.position = Vector3(0.0, 1.0, 0.0)
	add_child(colisao)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 40
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 3.1, 0.0)
	_rotulo.text = "Altar da Ascensão\nE — enfrentar o deus"
	add_child(_rotulo)
