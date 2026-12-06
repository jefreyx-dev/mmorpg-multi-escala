# Monstro do mundo (Marco 15): visual low-poly, rótulo e estado de disponível.
# A lógica de combate e respawn fica no main.gd e no mob_system.gd.
extends StaticBody3D

const Cfg = preload("res://data/game_config.gd")

var mob_id := ""
var spawn_id := ""
var dados_mob: Dictionary = {}

var _disponivel := true
var _visual: Node3D
var _rotulo: Label3D
var _fase := 0.0
var _escala := 1.0


func configurar(dados: Dictionary, id_spawn: String) -> void:
	dados_mob = dados
	mob_id = str(dados.get("id", ""))
	spawn_id = id_spawn
	_escala = clampf(float(dados.get("escala", 1.0)), 0.5, 5.0)


func _ready() -> void:
	collision_layer = Cfg.CAMADA_OBSTACULOS
	collision_mask = 0
	_construir_colisao()
	_construir_visual()
	_construir_rotulo()


func disponivel() -> bool:
	return _disponivel


func definir_disponivel(valor: bool) -> void:
	_disponivel = valor
	visible = valor
	collision_layer = Cfg.CAMADA_OBSTACULOS if valor else 0
	if not valor:
		_visual.position.y = 0.0


func definir_rotulo_visivel(valor: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = valor


func rotulo_visivel() -> bool:
	return _rotulo != null and _rotulo.visible


func _process(delta: float) -> void:
	if not _disponivel or _visual == null:
		return
	_fase += delta
	_visual.position.y = sin(_fase * 2.2) * 0.06


func _construir_colisao() -> void:
	var colisao := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(1.1, 1.8, 1.1) * _escala
	colisao.shape = forma
	colisao.position.y = 0.9 * _escala
	add_child(colisao)


func _construir_rotulo() -> void:
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.01
	_rotulo.font_size = 34
	_rotulo.outline_size = 8
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, 2.4 * _escala, 0.0)
	_rotulo.text = "%s\nNível %d — E: lutar (ação)  |  F: atacar" % [
		str(dados_mob.get("nome", "Monstro")), int(dados_mob.get("nivel", 1))
	]
	add_child(_rotulo)


func _construir_visual() -> void:
	_visual = Node3D.new()
	_visual.scale = Vector3.ONE * _escala
	add_child(_visual)
	var cor := Color(str(dados_mob.get("cor", "9e3f3f")))
	match str(dados_mob.get("visual", "fera")):
		"inseto":
			_construir_inseto(cor)
		"humanoide":
			_construir_humanoide(cor)
		"golem":
			_construir_golem(cor)
		_:
			_construir_fera(cor)


func _construir_fera(cor: Color) -> void:
	# Corpo em caixa alongada com peito e cabeça arredondados (Marco 18).
	# Nada de CapsuleMesh: tudo é caixa/esfera/cilindro low-poly.
	_caixa(Vector3(0.80, 0.60, 1.45), cor, Vector3(0.0, 0.72, 0.0))
	_caixa(Vector3(0.68, 0.52, 0.55), cor.lightened(0.05), Vector3(0.0, 0.80, -0.72))
	_esfera(0.36, cor.lightened(0.08), Vector3(0.0, 0.92, -1.02))
	_caixa(Vector3(0.30, 0.24, 0.34), cor.darkened(0.18), Vector3(0.0, 0.82, -1.30))
	_cristal(0.11, cor.darkened(0.1), Vector3(-0.20, 1.16, -0.96))
	_cristal(0.11, cor.darkened(0.1), Vector3(0.20, 1.16, -0.96))
	_esfera(0.06, Color("ffd23f"), Vector3(-0.13, 1.00, -1.33))
	_esfera(0.06, Color("ffd23f"), Vector3(0.13, 1.00, -1.33))
	var patas := [
		Vector3(-0.35, 0.25, -0.4), Vector3(0.35, 0.25, -0.4),
		Vector3(-0.35, 0.25, 0.4), Vector3(0.35, 0.25, 0.4)
	]
	for pata in patas:
		_caixa(Vector3(0.16, 0.5, 0.16), cor.darkened(0.25), pata)
	_cilindro(0.08, 0.6, cor.darkened(0.1), Vector3(0.0, 0.85, 0.85), Vector3(55.0, 0.0, 0.0), 4)


func _construir_inseto(cor: Color) -> void:
	var corpo := _esfera(0.5, cor, Vector3(0.0, 0.55, 0.0))
	corpo.scale = Vector3(1.0, 0.65, 1.25)
	_esfera(0.28, cor.lightened(0.1), Vector3(0.0, 0.58, -0.62))
	_esfera(0.07, Color("ff4a4a"), Vector3(-0.12, 0.65, -0.84))
	_esfera(0.07, Color("ff4a4a"), Vector3(0.12, 0.65, -0.84))
	var pernas := [
		Vector3(-0.5, 0.28, -0.35), Vector3(0.5, 0.28, -0.35),
		Vector3(-0.55, 0.28, 0.0), Vector3(0.55, 0.28, 0.0),
		Vector3(-0.5, 0.28, 0.35), Vector3(0.5, 0.28, 0.35)
	]
	for perna in pernas:
		_caixa(Vector3(0.07, 0.5, 0.07), cor.darkened(0.3), perna, Vector3(0.0, 0.0, 18.0))
	_cilindro(0.1, 0.45, cor.darkened(0.2), Vector3(0.0, 0.75, 0.72), Vector3(60.0, 0.0, 0.0), 5)


func _construir_humanoide(cor: Color) -> void:
	# Torso em caixa, cabeça esférica, braços e pernas cilíndricos/caixas.
	_caixa(Vector3(0.72, 0.90, 0.40), cor, Vector3(0.0, 1.10, 0.0))
	_esfera(0.32, cor.lightened(0.1), Vector3(0.0, 1.90, 0.0))
	_cilindro(0.12, 0.85, cor.darkened(0.1), Vector3(-0.50, 1.10, 0.0), Vector3(0.0, 0.0, 12.0), 5)
	_cilindro(0.12, 0.85, cor.darkened(0.1), Vector3(0.50, 1.10, 0.0), Vector3(0.0, 0.0, -12.0), 5)
	_caixa(Vector3(0.22, 0.60, 0.26), cor.darkened(0.2), Vector3(-0.20, 0.30, 0.0))
	_caixa(Vector3(0.22, 0.60, 0.26), cor.darkened(0.2), Vector3(0.20, 0.30, 0.0))


func _construir_golem(cor: Color) -> void:
	_caixa(Vector3(1.0, 1.2, 0.7), cor, Vector3(0.0, 1.0, 0.0))
	_caixa(Vector3(0.55, 0.5, 0.55), cor.lightened(0.1), Vector3(0.0, 1.85, 0.0))
	_caixa(Vector3(0.3, 1.0, 0.3), cor.darkened(0.15), Vector3(-0.72, 1.05, 0.0))
	_caixa(Vector3(0.3, 1.0, 0.3), cor.darkened(0.15), Vector3(0.72, 1.05, 0.0))
	_caixa(Vector3(0.35, 0.8, 0.4), cor.darkened(0.25), Vector3(-0.28, 0.4, 0.0))
	_caixa(Vector3(0.35, 0.8, 0.4), cor.darkened(0.25), Vector3(0.28, 0.4, 0.0))
	_cristal(0.17, Color("bff1ff"), Vector3(-0.4, 1.75, 0.0))
	_cristal(0.14, Color("bff1ff"), Vector3(0.4, 1.75, 0.0))


func _nova_malha(malha: Mesh, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instancia := MeshInstance3D.new()
	instancia.mesh = malha
	instancia.material_override = Cfg.criar_material(cor)
	instancia.position = pos
	instancia.rotation_degrees = giro
	_visual.add_child(instancia)
	return instancia


func _caixa(tamanho: Vector3, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO) -> void:
	var malha := BoxMesh.new()
	malha.size = tamanho
	_nova_malha(malha, cor, pos, giro)


func _esfera(raio: float, cor: Color, pos: Vector3) -> MeshInstance3D:
	var malha := SphereMesh.new()
	malha.radius = raio
	malha.height = raio * 2.0
	malha.radial_segments = 8
	malha.rings = 4
	return _nova_malha(malha, cor, pos)


func _cilindro(raio: float, altura: float, cor: Color, pos: Vector3, giro: Vector3 = Vector3.ZERO, lados: int = 8) -> void:
	var malha := CylinderMesh.new()
	malha.top_radius = raio
	malha.bottom_radius = raio
	malha.height = altura
	malha.radial_segments = lados
	malha.rings = 1
	_nova_malha(malha, cor, pos, giro)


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
