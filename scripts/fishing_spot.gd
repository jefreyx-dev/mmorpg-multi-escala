# Ponto de pesca do mundo.
# NÃO é um nó de farm em terra: é um disco de água com boia, na margem do
# lago ou do pântano. O jogador fica na borda (a água bloqueia a passagem)
# e pesca com E. Segue o mesmo padrão de farm_node.gd (configurar, _ready,
# disponivel, usar, avancar_tempo, definir_rotulo_visivel), para o main.gd
# tratar os dois da mesma forma onde der.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")

var spot_id := ""
var nome_ponto := "Lago"
var tipo_ponto := "lago"
var recarga := 18.0
var cor_agua := Color("3d8fd1")
var raio_agua := 4.0

var _restante := 0.0
var _rotulo: Label3D
var _visual: Node3D
var _boia: MeshInstance3D
var _boia_visivel := false
var _mordida := false
var _tempo_animacao := 0.0
var _posicao_boia := Vector3.ZERO


func configurar(id: String, nome: String, tipo: String, cor: Color, tempo: float, raio: float = 4.0) -> void:
	spot_id = id
	nome_ponto = nome
	tipo_ponto = tipo
	cor_agua = cor
	recarga = tempo
	raio_agua = raio


func _ready() -> void:
	# A água é obstáculo: o jogador para na margem e pesca da borda.
	# Por isso o alcance da pesca (FishingSystem.ALCANCE_PESCA = 5.8) é
	# medido até o centro do disco, não até a borda.
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_rotulo()
	_construir_colisao()
	_construir_boia()
	_atualizar_rotulo()


func disponivel() -> bool:
	return _restante <= 0.0


# Usa o ponto e começa a recarga (só depois de pescar ou do peixe escapar
# com a linha no fim; perder a mordida não consome o ponto).
func usar() -> void:
	_restante = recarga
	esconder_boia()
	_atualizar_rotulo()


# Também serve para os testes avançarem o tempo sem esperar de verdade.
func avancar_tempo(segundos: float) -> void:
	if _restante <= 0.0:
		return
	_restante = maxf(0.0, _restante - segundos)
	_atualizar_rotulo()


func _process(delta: float) -> void:
	if _restante > 0.0:
		avancar_tempo(delta)
	if _boia_visivel and _boia != null:
		# A boia balança na água; na mordida ela afunda e treme.
		_tempo_animacao += delta
		if _mordida:
			_boia.position = _posicao_boia + Vector3(0.0, -0.08 + sin(_tempo_animacao * 22.0) * 0.03, 0.0)
		else:
			_boia.position = _posicao_boia + Vector3(0.0, sin(_tempo_animacao * 2.0) * 0.04, 0.0)


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = raio_agua
	forma.height = 0.6
	colisao.shape = forma
	colisao.position.y = 0.3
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
	if _boia_visivel:
		_rotulo.text = "%s\nPescando..." % nome_ponto
		_rotulo.modulate = Color("bfe8ff")
	elif disponivel():
		_rotulo.text = "%s\nE — pescar" % nome_ponto
		_rotulo.modulate = Color.WHITE
	else:
		_rotulo.text = "%s\nRegenerando %ds" % [nome_ponto, ceili(_restante)]
		_rotulo.modulate = Color("a8a8a8")


# Esconde os rótulos enquanto um painel está aberto (evita texto sobre a UI).
func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


# A boia aparece no arremesso e some no fim da pesca.
func mostrar_boia() -> void:
	_boia_visivel = true
	_mordida = false
	if _boia != null:
		_boia.visible = true
	_atualizar_rotulo()


func esconder_boia() -> void:
	_boia_visivel = false
	_mordida = false
	if _boia != null:
		_boia.visible = false
	_atualizar_rotulo()


# O peixe mordeu: a boia afunda. O main.gd mostra o "!" no HUD junto.
func mostrar_mordida() -> void:
	_mordida = true


func limpar_mordida() -> void:
	_mordida = false


func _construir_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)

	# Disco de água: azul, levemente transparente, um pouco acima do chão
	# para não brigar com o disco da área (que fica em y = 0.025).
	var agua := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = raio_agua
	disco.bottom_radius = raio_agua
	disco.height = 0.06
	disco.radial_segments = 32
	disco.rings = 1
	agua.mesh = disco
	var material_agua := Cfg.criar_material(cor_agua)
	material_agua.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_agua.albedo_color = Color(cor_agua.r, cor_agua.g, cor_agua.b, 0.85)
	agua.material_override = material_agua
	agua.position.y = 0.06
	_visual.add_child(agua)

	# Anel de areia/pedra na borda, para o lago não parecer um círculo solto.
	var borda := MeshInstance3D.new()
	var anel := CylinderMesh.new()
	anel.top_radius = raio_agua + 0.5
	anel.bottom_radius = raio_agua + 0.5
	anel.height = 0.05
	anel.radial_segments = 32
	anel.rings = 1
	borda.mesh = anel
	borda.material_override = Cfg.criar_material(Color("d9c9a0"))
	borda.position.y = 0.03
	_visual.add_child(borda)

	# Três juncos na borda, só para o ponto ser fácil de achar de longe.
	for i in 3:
		var angulo := TAU * float(i) / 3.0 + 0.6
		var ponto := Vector3(cos(angulo) * (raio_agua + 0.3), 0.0, sin(angulo) * (raio_agua + 0.3))
		var junco := MeshInstance3D.new()
		var cilindro := CylinderMesh.new()
		cilindro.top_radius = 0.05
		cilindro.bottom_radius = 0.05
		cilindro.height = 1.1
		cilindro.radial_segments = 5
		cilindro.rings = 1
		junco.mesh = cilindro
		junco.material_override = Cfg.criar_material(Color("7a8f4a"))
		junco.position = ponto + Vector3(0.0, 0.55, 0.0)
		_visual.add_child(junco)


func _construir_boia() -> void:
	# Bolinha vermelha e branca no meio da água. Começa escondida.
	_boia = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.16
	esfera.height = 0.32
	esfera.radial_segments = 8
	esfera.rings = 4
	_boia.mesh = esfera
	_boia.material_override = Cfg.criar_material(Color("ff5c5c"))
	_posicao_boia = Vector3(0.0, 0.14, 0.0)
	_boia.position = _posicao_boia
	_boia.visible = false
	add_child(_boia)
