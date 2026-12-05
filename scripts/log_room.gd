# Sala de Log (Marco 20).
# Pequena construção com um diorama giratório do mundo. A lógica do registro
# fica em log_system.gd; o painel fica no main.gd. A câmera entra no zoom
# máximo (aproximado) para apresentar o diorama ao jogador.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")
const Estilo = preload("res://scripts/visual_style.gd")

var _diorama: Node3D
var _rotulo: Label3D


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_colisao()
	_construir_rotulo()


func _process(delta: float) -> void:
	if _diorama != null:
		_diorama.rotation.y += delta * 0.25


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


# Ponto que a câmera mira ao abrir o painel: o centro do diorama.
func posicao_diorama() -> Vector3:
	return global_position + Vector3(0.0, 1.55, 0.0)


func _construir_visual() -> void:
	# Piso circular e seis pilares, formando uma sala aberta (gazebo).
	Estilo.cilindro(self, 3.5, 0.22, Color("6b5a45"), Vector3(0.0, 0.11, 0.0), Vector3.ZERO, 12)
	for i in 6:
		var angulo := TAU * float(i) / 6.0
		var x := cos(angulo) * 3.0
		var z := sin(angulo) * 3.0
		Estilo.cilindro(self, 0.16, 2.7, Color("7a4e2d"), Vector3(x, 1.5, z), Vector3.ZERO, 6)
	Estilo.cone(self, 4.1, 1.7, Color("9e4a3a"), Vector3(0.0, 3.35, 0.0), Vector3.ZERO, 8)
	Estilo.esfera(self, 0.22, Color("ffd23f"), Vector3(0.0, 4.35, 0.0))
	Estilo.esfera(self, 0.10, Color("fff3b0"), Vector3(0.0, 4.35, 0.0))
	# Placa acima da entrada.
	Estilo.caixa(self, Vector3(2.2, 0.55, 0.10), Color("3a2a20"), Vector3(0.0, 2.55, 3.05))

	# Mesa central que sustenta o diorama.
	Estilo.cilindro(self, 1.7, 0.9, Color("5a3f2a"), Vector3(0.0, 0.65, 0.0), Vector3.ZERO, 10)
	Estilo.cilindro(self, 1.95, 0.14, Color("8a6a44"), Vector3(0.0, 1.17, 0.0), Vector3.ZERO, 12)

	# Diorama: uma ilha em miniatura, com cidade, floresta, montanha,
	# água e um pequeno herói. Gira devagar para parecer vivo.
	_diorama = Node3D.new()
	_diorama.position = Vector3(0.0, 1.24, 0.0)
	add_child(_diorama)
	Estilo.cilindro(_diorama, 1.28, 0.16, Color("5a9e4b"), Vector3(0.0, 0.08, 0.0), Vector3.ZERO, 14)
	Estilo.cilindro(_diorama, 0.52, 0.18, Color("8a6a44"), Vector3(0.55, 0.17, 0.35), Vector3.ZERO, 10)
	Estilo.cilindro(_diorama, 0.46, 0.10, Color(0.24, 0.56, 0.82, 0.9), Vector3(-0.55, 0.16, 0.42), Vector3.ZERO, 12)

	# Cidade em miniatura: casas com telhado.
	var casas: Array[Vector3] = [
		Vector3(0.48, 0.26, 0.28), Vector3(0.72, 0.26, 0.52),
		Vector3(0.38, 0.26, 0.62), Vector3(0.62, 0.26, 0.14),
	]
	for pos in casas:
		Estilo.caixa(_diorama, Vector3(0.18, 0.20, 0.18), Color("d9c9a0"), pos)
		Estilo.cone(_diorama, 0.15, 0.14, Color("9e4a3a"), pos + Vector3(0.0, 0.17, 0.0), Vector3.ZERO, 4)

	# Floresta em miniatura.
	var arvores: Array[Vector3] = [
		Vector3(-0.30, 0.24, -0.50), Vector3(-0.52, 0.24, -0.30),
		Vector3(-0.18, 0.24, -0.70), Vector3(-0.70, 0.24, -0.55),
		Vector3(-0.42, 0.24, -0.78), Vector3(-0.80, 0.24, -0.20),
	]
	for pos in arvores:
		Estilo.cilindro(_diorama, 0.035, 0.14, Color("7a4e2d"), pos + Vector3(0.0, -0.05, 0.0), Vector3.ZERO, 5)
		Estilo.cone(_diorama, 0.13, 0.26, Color("2f6b3a"), pos + Vector3(0.0, 0.12, 0.0), Vector3.ZERO, 6)

	# Montanha ao fundo.
	Estilo.cone(_diorama, 0.30, 0.55, Color("8d8d95"), Vector3(0.05, 0.36, -0.55), Vector3.ZERO, 6)
	Estilo.cone(_diorama, 0.14, 0.20, Color("eef3f7"), Vector3(0.05, 0.62, -0.55), Vector3.ZERO, 6)

	# Pequeno herói no centro e um sol flutuante.
	Estilo.cilindro(_diorama, 0.055, 0.16, Color("3b6fd4"), Vector3(0.0, 0.24, 0.05), Vector3.ZERO, 6)
	Estilo.esfera(_diorama, 0.06, Color("e8c39e"), Vector3(0.0, 0.36, 0.05))
	Estilo.esfera(_diorama, 0.12, Color("ffd23f"), Vector3(0.0, 0.95, 0.0))

	# Livro de registro aberto na borda da mesa.
	Estilo.caixa(self, Vector3(0.62, 0.10, 0.42), Color("f1e6c8"), Vector3(1.35, 1.29, 0.75))
	Estilo.caixa(self, Vector3(0.28, 0.03, 0.34), Color("d9c9a0"), Vector3(1.20, 1.35, 0.75))
	Estilo.caixa(self, Vector3(0.28, 0.03, 0.34), Color("d9c9a0"), Vector3(1.50, 1.35, 0.75))


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(7.0, 3.0, 7.0)
	colisao.shape = forma
	colisao.position = Vector3(0.0, 1.5, 0.0)
	add_child(colisao)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 40
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 4.9, 0.0)
	_rotulo.text = "Sala de Log\nE — abrir o registro"
	add_child(_rotulo)
