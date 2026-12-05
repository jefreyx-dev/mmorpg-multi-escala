# Santuário/altar do mundo (Opção B da prece).
# Segue o padrão de fishing_spot.gd / city.gd: StaticBody3D com configurar(),
# rótulo flutuante e definir_rotulo_visivel(). O jogador chega perto, aperta
# E, ajoelha de frente para o altar e oferece um item de mana. O painel e o
# minigame de canalização vivem no main.gd.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")

var santuario_id := ""
var nome_santuario := "Santuário"
var deus_id := ""
var deus_nome := "Deusa"
var area_id := "floresta"
var cor_luz := Color("7adf8a")
var descricao := ""

var _rotulo: Label3D
var _cristal: MeshInstance3D
var _anel: MeshInstance3D
var _tempo := 0.0


func configurar(dados: Dictionary) -> void:
	santuario_id = str(dados.get("id", ""))
	nome_santuario = str(dados.get("nome", "Santuário"))
	deus_id = str(dados.get("deus_id", ""))
	deus_nome = str(dados.get("deus_nome", "Deusa"))
	area_id = str(dados.get("area_id", "floresta"))
	cor_luz = Color(str(dados.get("cor", "7adf8a")))
	descricao = str(dados.get("descricao", ""))


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_visual()
	_construir_rotulo()
	_construir_colisao()


func disponivel() -> bool:
	return true


# Ponto que o personagem encara e a câmera usa como referência do altar.
func ponto_altar() -> Vector3:
	return global_position + Vector3(0.0, 1.05, 0.0)


func definir_rotulo_visivel(visivel: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = visivel


func _process(delta: float) -> void:
	_tempo += delta
	if _cristal != null:
		_cristal.position.y = 2.05 + sin(_tempo * 1.8) * 0.10
		_cristal.rotation.y += delta * 0.8
	if _anel != null:
		_anel.rotation.y -= delta * 0.25


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 48
	_rotulo.outline_size = 10
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 3.15, 0.0)
	_rotulo.text = "%s\nE — rezar à %s" % [nome_santuario, deus_nome]
	_rotulo.modulate = Color("d9ffe3")
	add_child(_rotulo)


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 1.25
	forma.height = 0.8
	colisao.shape = forma
	colisao.position.y = 0.4
	add_child(colisao)


func _construir_visual() -> void:
	# Base circular de pedra.
	var base := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.55
	disco.bottom_radius = 1.75
	disco.height = 0.30
	disco.radial_segments = 16
	disco.rings = 1
	base.mesh = disco
	base.material_override = Cfg.criar_material(Color("6f7468"))
	base.position.y = 0.15
	add_child(base)

	# Altar central de pedra com tampo.
	_caixa(Vector3(1.25, 0.95, 0.95), Color("8b8f83"), Vector3(0.0, 0.78, 0.0))
	_caixa(Vector3(1.55, 0.16, 1.25), Color("a6aa9c"), Vector3(0.0, 1.32, 0.0))

	# Anel de runas no chão.
	_anel = MeshInstance3D.new()
	var anel := TorusMesh.new()
	anel.inner_radius = 2.05
	anel.outer_radius = 2.18
	anel.rings = 24
	anel.ring_segments = 8
	_anel.mesh = anel
	var material_anel := Cfg.criar_material(cor_luz)
	material_anel.emission_enabled = true
	material_anel.emission = cor_luz
	material_anel.emission_energy_multiplier = 0.8
	_anel.material_override = material_anel
	_anel.position.y = 0.08
	add_child(_anel)

	# Quatro pedras pequenas em volta.
	for i in 4:
		var angulo := TAU * float(i) / 4.0 + 0.4
		var pos := Vector3(cos(angulo) * 1.9, 0.45, sin(angulo) * 1.9)
		_caixa(Vector3(0.28, 0.9, 0.28), Color("777c70"), pos)

	# Cristal flutuante: o brilho que identifica o santuário de longe.
	_cristal = MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 0.34
	esfera.height = 0.68
	esfera.radial_segments = 8
	esfera.rings = 4
	_cristal.mesh = esfera
	var material_cristal := Cfg.criar_material(cor_luz)
	material_cristal.emission_enabled = true
	material_cristal.emission = cor_luz
	material_cristal.emission_energy_multiplier = 1.8
	material_cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material_cristal.albedo_color = Color(cor_luz.r, cor_luz.g, cor_luz.b, 0.85)
	_cristal.material_override = material_cristal
	_cristal.position.y = 2.05
	_cristal.scale = Vector3(0.75, 1.35, 0.75)
	add_child(_cristal)

	var luz := OmniLight3D.new()
	luz.light_color = cor_luz
	luz.light_energy = 1.1
	luz.omni_range = 6.5
	luz.position.y = 2.0
	add_child(luz)


func _caixa(tamanho: Vector3, cor: Color, pos: Vector3) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = tamanho
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor)
	instancia.position = pos
	add_child(instancia)
	return instancia
