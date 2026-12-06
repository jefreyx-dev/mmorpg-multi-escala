# Animal do mundo: fica parado, passeia de forma aleatória perto do ponto
# onde nasceu e expõe um ponto de interação para a caça/pesca futura.
#
# A cena concreta (scenes/animals/*.tscn) define o GLTF, a altura e o texto.
# O animal não tem corpo físico: só uma Area3D de interação, para o jogador
# atravessar sem travar. A altura acompanha o terreno procedural.
extends "res://scripts/animated_creature.gd"

const GeradorPlaneta = preload("res://scripts/planet_generator.gd")

@export var caminho_modelo := ""
@export var altura_alvo := 1.2
@export var nome_animal := "Animal"
@export var raio_passeio := 8.0
@export var velocidade_passeio := 1.0
@export var usar_altura_terreno := true
@export var raio_interacao := 2.4
@export var texto_prompt := "E — observar animal (caça em breve)"

var _origem := Vector3.ZERO
var _destino := Vector3.ZERO
var _estado := "parado"
var _tempo_estado := 0.0
var _area: Area3D
var _rotulo: Label3D
var _jogador_perto := false
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_origem = global_position
	# Seed estável por nome e posição: o mesmo animal passeia de forma
	# parecida ao recarregar, sem precisar gravar nada no save.
	_rng.seed = absi(hash("%s|%s" % [name, str(global_position)]))
	if not configurar(caminho_modelo, altura_alvo):
		# O componente já cria uma caixa de fallback; só avisa no console.
		push_warning("Animal usando fallback visual: %s" % name)
	if usar_altura_terreno:
		_aplicar_altura_terreno()
	_construir_interacao()
	_escolher_parado()


func _process(delta: float) -> void:
	_tempo_estado -= delta
	if _estado == "parado":
		if _tempo_estado <= 0.0:
			_escolher_andar()
		return
	var direcao := _destino - global_position
	direcao.y = 0.0
	if direcao.length() < 0.25 or _tempo_estado <= 0.0:
		_escolher_parado()
		return
	global_position += direcao.normalized() * velocidade_passeio * delta
	if usar_altura_terreno:
		var altura := GeradorPlaneta.altura(global_position.x, global_position.z)
		if altura < 0.2:
			# Entrou na água ou numa encosta inválida: volta a pastar.
			_escolher_parado()
			return
		global_position.y = altura
	# A frente do projeto é -Z; o modelo já foi virado em PI no componente.
	var alvo_rot := atan2(-direcao.x, -direcao.z)
	rotation.y = lerp_angle(rotation.y, alvo_rot, minf(1.0, delta * 6.0))


func _aplicar_altura_terreno() -> void:
	var altura := GeradorPlaneta.altura(global_position.x, global_position.z)
	if altura >= 0.2:
		global_position.y = altura


func _escolher_parado() -> void:
	_estado = "parado"
	_tempo_estado = _rng.randf_range(2.0, 6.0)
	tocar_idle()


func _escolher_andar() -> void:
	for _tentativa in 10:
		var angulo := _rng.randf_range(0.0, TAU)
		var distancia := _rng.randf_range(2.0, maxf(2.0, raio_passeio))
		var x := _origem.x + cos(angulo) * distancia
		var z := _origem.z + sin(angulo) * distancia
		var y := _origem.y
		if usar_altura_terreno:
			y = GeradorPlaneta.altura(x, z)
			if y < 0.2:
				continue
		_destino = Vector3(x, y, z)
		_estado = "andando"
		_tempo_estado = 8.0
		tocar_movimento(false)
		return
	_escolher_parado()


# --- Ponto de interação -------------------------------------------------

func _construir_interacao() -> void:
	# Area3D só para detectar o jogador e mostrar o rótulo; não bloqueia.
	_area = Area3D.new()
	_area.name = "AreaInteracao"
	_area.collision_layer = 0
	_area.collision_mask = Cfg.CAMADA_JOGADOR
	add_child(_area)
	var colisao := CollisionShape3D.new()
	var esfera := SphereShape3D.new()
	esfera.radius = maxf(1.0, raio_interacao)
	colisao.shape = esfera
	colisao.position.y = maxf(0.5, altura_alvo * 0.5)
	_area.add_child(colisao)
	_area.body_entered.connect(_ao_entrar_area)
	_area.body_exited.connect(_ao_sair_area)

	# Marker3D é o gancho que a caça/pesca futura pode usar para mirar.
	var marcador := Marker3D.new()
	marcador.name = "PontoInteracao"
	marcador.position = Vector3(0.0, maxf(0.5, altura_alvo * 0.5), -maxf(0.5, altura_alvo * 0.6))
	add_child(marcador)

	_rotulo = Label3D.new()
	_rotulo.name = "RotuloInteracao"
	_rotulo.text = texto_prompt
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.no_depth_test = true
	_rotulo.pixel_size = 0.008
	_rotulo.font_size = 28
	_rotulo.outline_size = 7
	_rotulo.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	_rotulo.position = Vector3(0.0, altura_alvo + 0.6, 0.0)
	_rotulo.visible = false
	add_child(_rotulo)


func _ao_entrar_area(corpo: Node3D) -> void:
	if corpo is CharacterBody3D and (corpo.collision_layer & Cfg.CAMADA_JOGADOR) != 0:
		_jogador_perto = true
		if _rotulo != null:
			_rotulo.visible = true


func _ao_sair_area(corpo: Node3D) -> void:
	if corpo is CharacterBody3D and (corpo.collision_layer & Cfg.CAMADA_JOGADOR) != 0:
		_jogador_perto = false
		if _rotulo != null:
			_rotulo.visible = false


func definir_rotulo_visivel(valor: bool) -> void:
	if _rotulo != null:
		_rotulo.visible = valor and _jogador_perto


func rotulo_visivel() -> bool:
	return _rotulo != null and _rotulo.visible


func ponto_interacao() -> Vector3:
	var marcador := get_node_or_null("PontoInteracao") as Node3D
	if marcador != null:
		return marcador.global_position
	return global_position + Vector3(0.0, altura_alvo * 0.5, 0.0)


func texto_interacao() -> String:
	return texto_prompt


# Gancho para a caça/pesca futura. Por enquanto só devolve os dados do
# animal; nenhum item, XP ou estado é alterado.
func interagir() -> Dictionary:
	return {
		"ok": true,
		"animal": nome_animal,
		"tipo": "caça",
		"ponto": ponto_interacao(),
		"mensagem": "%s observa você. A caça será adicionada em um próximo marco." % nome_animal,
	}
