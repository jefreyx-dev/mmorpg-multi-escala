# Efeito visual dos poderes climáticos (Marco 25).
# Um anel low-poly que expande até a largura do poder e desaparece. A cena é
# criada por main.gd no ponto do poder; a lógica fica em climate_power_system.gd.
extends Node3D

var _raio := 10.0
var _cor := Color("d9b45a")
var _duracao := 2.5
var _tempo := 0.0
var _anel: MeshInstance3D
var _material: StandardMaterial3D


func configurar(raio: float, cor: Color, duracao: float = 2.5) -> void:
	_raio = maxf(1.0, raio)
	_cor = cor
	_duracao = maxf(0.5, duracao)


func _ready() -> void:
	add_to_group("efeito_clima")
	_anel = MeshInstance3D.new()
	var malha := TorusMesh.new()
	malha.inner_radius = 0.92
	malha.outer_radius = 1.0
	malha.rings = 32
	malha.ring_segments = 8
	_anel.mesh = malha
	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(_cor.r, _cor.g, _cor.b, 0.85)
	_material.emission_enabled = true
	_material.emission = _cor
	_material.emission_energy_multiplier = 2.0
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_anel.material_override = _material
	_anel.position.y = 0.08
	add_child(_anel)
	_aplicar_escala(0.2)


func _process(delta: float) -> void:
	_tempo += delta
	var t := clampf(_tempo / _duracao, 0.0, 1.0)
	# Expande rápido e desacelera, como uma onda de choque.
	var expansao := 1.0 - pow(1.0 - t, 2.0)
	_aplicar_escala(lerpf(0.2, 1.0, expansao))
	if _material != null:
		var cor := _material.albedo_color
		cor.a = (1.0 - t) * 0.85
		_material.albedo_color = cor
		_material.emission_energy_multiplier = 2.0 * (1.0 - t)
	if t >= 1.0:
		queue_free()


func _aplicar_escala(fator: float) -> void:
	if _anel == null:
		return
	var escala := _raio * fator
	_anel.scale = Vector3(escala, 1.0, escala)
