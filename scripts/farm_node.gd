# Nó de coleta do mundo (Marco 13A).
# Cada nó tem uma profissão, um visual low-poly próprio, um rótulo flutuante
# e uma recarga depois de ser usado.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")

var profissao_id := ""
var nome_profissao := ""
var recarga := 20.0
var cor_base := Color("8d8d95")

var _restante := 0.0
var _rotulo: Label3D
var _visual: Node3D


func configurar(id: String, nome: String, cor: Color, tempo: float) -> void:
	profissao_id = id
	nome_profissao = nome
	cor_base = cor
	recarga = tempo


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_rotulo()
	_construir_colisao()
	_atualizar_rotulo()


func disponivel() -> bool:
	return _restante <= 0.0


# Usa o nó e começa a recarga.
func usar() -> void:
	_restante = recarga
	if _visual != null:
		_visual.scale = Vector3(0.55, 0.55, 0.55)
	_atualizar_rotulo()


# Também serve para os testes avançarem o tempo sem esperar de verdade.
func avancar_tempo(segundos: float) -> void:
	if _restante <= 0.0:
		return
	_restante = maxf(0.0, _restante - segundos)
	if _restante <= 0.0 and _visual != null:
		_visual.scale = Vector3.ONE
	_atualizar_rotulo()


func _process(delta: float) -> void:
	if _restante > 0.0:
		avancar_tempo(delta)


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.3, 0.9, 1.1)
	colisao.shape = forma
	colisao.position.y = 0.45
	add_child(colisao)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 48
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 1.9, 0.0)
	add_child(_rotulo)


func _atualizar_rotulo() -> void:
	if _rotulo == null:
		return
	if disponivel():
		_rotulo.text = "%s\nE — coletar" % nome_profissao
		_rotulo.modulate = Color.WHITE
	else:
		_rotulo.text = "%s\nRegenerando %ds" % [nome_profissao, ceili(_restante)]
		_rotulo.modulate = Color("a8a8a8")


# Esconde os rótulos enquanto um painel está aberto (evita texto sobre a UI).
func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _construir_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	match profissao_id:
		"mineracao":
			_caixa(Vector3(1.3, 0.5, 1.0), cor_base, Vector3(0.0, 0.25, 0.0))
			_caixa(Vector3(0.7, 0.55, 0.7), cor_base.lightened(0.12), Vector3(0.38, 0.62, 0.1), Vector3(0.0, 25.0, 0.0))
			_cristal(0.22, Color("6ec8ff"), Vector3(0.08, 1.0, 0.0))
		"coleta_ervas":
			_esfera(0.55, Color("4f9e4f"), Vector3(0.0, 0.5, 0.0))
			_esfera(0.35, Color("5fae5a"), Vector3(-0.42, 0.3, 0.24))
			_esfera(0.1, Color("ffd23f"), Vector3(0.18, 0.95, 0.1))
			_esfera(0.09, Color("ff8fb1"), Vector3(-0.3, 0.8, -0.18))
			_esfera(0.08, Color("fff1a8"), Vector3(0.45, 0.62, -0.2))
		"lenha":
			_cilindro(0.18, 1.1, Color("7a4e2d"), Vector3(0.0, 0.2, -0.22), Vector3(0.0, 0.0, 90.0))
			_cilindro(0.18, 1.1, Color("8a5a34"), Vector3(0.0, 0.2, 0.22), Vector3(0.0, 0.0, 90.0))
			_cilindro(0.18, 1.0, Color("6b4226"), Vector3(0.0, 0.55, 0.0), Vector3(0.0, 0.0, 90.0))
			_cilindro(0.38, 0.45, Color("5e3a20"), Vector3(0.55, 0.22, 0.05))
		"pesca":
			_cilindro(1.0, 0.06, Color("3d8fd1"), Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 12)
			_caixa(Vector3(0.34, 0.14, 0.14), Color("ff9f43"), Vector3(0.15, 0.1, 0.1), Vector3(0.0, 20.0, 0.0))
			_cilindro(0.05, 0.9, Color("7a4e2d"), Vector3(-0.7, 0.45, 0.0))
		"agricultura":
			_caixa(Vector3(1.3, 0.2, 1.0), Color("6b4226"), Vector3(0.0, 0.1, 0.0))
			for i in 5:
				var x := -0.45 + float(i) * 0.22
				_cilindro(0.09, 0.45, Color("6fbf4a"), Vector3(x, 0.42, 0.0), Vector3.ZERO, 5)
			_esfera(0.14, Color("ffd23f"), Vector3(0.45, 0.62, 0.22))
		"caca":
			_caixa(Vector3(0.95, 0.45, 0.45), Color("b07a4a"), Vector3(0.0, 0.35, 0.0))
			_caixa(Vector3(0.32, 0.32, 0.32), Color("8a5a34"), Vector3(0.58, 0.5, 0.0))
			_cilindro(0.03, 0.5, Color("efe0b8"), Vector3(0.52, 0.85, 0.12), Vector3(0.0, 0.0, -20.0), 4)
			_cilindro(0.03, 0.5, Color("efe0b8"), Vector3(0.52, 0.85, -0.12), Vector3(0.0, 0.0, -20.0), 4)
			var patas := [
				Vector3(-0.35, 0.15, -0.15), Vector3(0.35, 0.15, -0.15),
				Vector3(-0.35, 0.15, 0.15), Vector3(0.35, 0.15, 0.15)
			]
			for pata in patas:
				_caixa(Vector3(0.1, 0.3, 0.1), Color("8a5a34"), pata)
		"alquimia":
			for i in 2:
				var x := -0.25 + 0.5 * float(i)
				_cilindro(0.06, 0.34, Color("f0e6d2"), Vector3(x, 0.17, 0.0), Vector3.ZERO, 6)
				var copa := _esfera(0.22, Color("8e5bd1"), Vector3(x, 0.42, 0.0))
				copa.scale = Vector3(1.0, 0.55, 1.0)
				_esfera(0.06, Color("e0c8ff"), Vector3(x + 0.1, 0.46, 0.1))
		"extracao_mana":
			_caixa(Vector3(1.0, 0.3, 0.9), Color("7a7f8a"), Vector3(0.0, 0.15, 0.0))
			_cristal(0.3, Color("4fc3e8"), Vector3(-0.2, 0.75, 0.0))
			_cristal(0.22, Color("8ee0ff"), Vector3(0.28, 0.62, 0.18))
			_cristal(0.16, Color("bff1ff"), Vector3(0.15, 0.55, -0.25))
		"criacao_animais":
			_esfera(0.5, Color("f3f0e6"), Vector3(0.0, 0.55, 0.0))
			_esfera(0.24, Color("d8c37a"), Vector3(0.52, 0.72, 0.0))
			_caixa(Vector3(0.08, 0.7, 0.08), Color("7a4e2d"), Vector3(-0.7, 0.35, 0.42))
			_caixa(Vector3(0.08, 0.7, 0.08), Color("7a4e2d"), Vector3(0.7, 0.35, 0.42))
			_caixa(Vector3(1.5, 0.08, 0.08), Color("8a5a34"), Vector3(0.0, 0.5, 0.42))
		_:
			_caixa(Vector3(1.0, 0.7, 1.0), cor_base, Vector3(0.0, 0.35, 0.0))


func _nova_malha(malha: Mesh, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor)
	instancia.position = pos
	instancia.rotation_degrees = giro
	_visual.add_child(instancia)
	return instancia


func _caixa(tamanho: Vector3, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var malha := BoxMesh.new()
	malha.size = tamanho
	return _nova_malha(malha, cor, pos, giro)


func _esfera(raio: float, cor: Color, pos: Vector3) -> MeshInstance3D:
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = 8
	malha.rings = 4
	return _nova_malha(malha, cor, pos)


func _cilindro(raio: float, altura: float, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO, lados: int = 8) -> MeshInstance3D:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	return _nova_malha(malha, cor, pos, giro)


# Cristal simples: um cone para cima e outro para baixo.
func _cristal(raio: float, cor: Color, pos: Vector3) -> void:
	var cima := CylinderMesh.new()
	cima.top_radius = 0.0
	cima.bottom_radius = raio
	cima.height = raio * 2.0
	cima.radial_segments = 5
	cima.rings = 1
	_nova_malha(cima, cor, pos + Vector3(0.0, raio, 0.0))
	var baixo := CylinderMesh.new()
	baixo.top_radius = raio
	baixo.bottom_radius = 0.0
	baixo.height = raio * 2.0
	baixo.radial_segments = 5
	baixo.rings = 1
	_nova_malha(baixo, cor.darkened(0.15), pos - Vector3(0.0, raio, 0.0))
