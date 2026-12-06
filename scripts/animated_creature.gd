# Criatura animada reutilizável (pacote Quaternius Animals).
#
# Carrega um GLTF de animal, normaliza a altura para um valor de jogo,
# aplica o cel-shading do projeto em cada superfície e usa o AnimationPlayer
# que já vem dentro do modelo. A colisão e a lógica (passeio, combate,
# interação) ficam nos scripts que usam este componente.
#
# O pacote de animais olha para +Z; a convenção do projeto é -Z, então o
# modelo é girado em PI. As animações são as do próprio GLTF:
# Idle, Walk, Gallop, Attack/Attack_Headbutt, Death, Idle_HitReact1 etc.
extends Node3D

const Cfg = preload("res://data/game_config.gd")

# Nomes de clipe por estado. A lista é resolvida na ordem; nem todo animal
# tem todos os clipes (por exemplo, o lobo tem Attack, o boi tem
# Attack_Headbutt e Attack_Kick).
const CLIPES_IDLE := ["Idle", "Idle_2", "Idle_Headlow", "Idle_2_HeadLow"]
const CLIPES_ANDAR := ["Walk"]
const CLIPES_CORRER := ["Gallop", "Gallop_Jump"]
const CLIPES_DANO := ["Idle_HitReact1", "Idle_HitReact2", "Hit_Chest"]
const CLIPES_MORTE := ["Death", "Death01"]
const CLIPES_COMER := ["Eating"]
const CLIPES_LOOP := [
	"Idle", "Idle_2", "Idle_Headlow", "Idle_2_HeadLow",
	"Walk", "Gallop", "Eating",
]

# Cache dos PackedScene por caminho. O mesmo GLTF é reutilizado por todas
# as instâncias (animais do mundo e inimigos do combate).
static var _modelos_cache: Dictionary = {}

var _modelo: Node3D
var _anim: AnimationPlayer
var _nome_atual := ""
var _velocidade_atual := 1.0
var _altura_alvo := 1.0


# Configura o modelo. "altura_alvo" é a altura final em metros (o modelo é
# escalado para caber nela). "tom" tinge as cores quando "tingir" é true.
# Devolve false se o GLTF não puder ser carregado; nesse caso uma caixa
# simples é usada como fallback para o jogo não ficar sem visual.
func configurar(caminho_modelo: String, altura_alvo: float = 1.0,
		tom: Color = Color.WHITE, tingir: bool = false) -> bool:
	_limpar()
	_altura_alvo = maxf(0.05, altura_alvo)
	var cena := _carregar_modelo(caminho_modelo)
	if cena == null:
		push_warning("Modelo de criatura não encontrado: %s" % caminho_modelo)
		_criar_fallback()
		return false
	_modelo = cena.instantiate() as Node3D
	if _modelo == null:
		push_warning("Falha ao instanciar a criatura: %s" % caminho_modelo)
		_criar_fallback()
		return false
	add_child(_modelo)

	# Normaliza a altura e coloca os pés em y = 0. O AABB é calculado
	# antes da rotação, mas a altura não muda com o giro em Y.
	_normalizar_altura()
	# O cel-shading é aplicado nas superfícies do SkinnedMesh; a textura
	# original não é usada porque o shader do projeto é de cor chapada.
	_aplicar_cel_shading(tom, tingir)
	# Quaternius Animals olha para +Z; o projeto usa -Z como frente.
	_modelo.rotation.y = PI

	_anim = _modelo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim == null:
		push_warning("Criatura sem AnimationPlayer: %s" % caminho_modelo)
		return false
	_configurar_animacoes()
	tocar_idle()
	return true


func _limpar() -> void:
	_modelo = null
	_anim = null
	_nome_atual = ""
	for filho in get_children():
		remove_child(filho)
		filho.free()


static func _carregar_modelo(caminho: String) -> PackedScene:
	if caminho.is_empty():
		return null
	if _modelos_cache.has(caminho):
		return _modelos_cache[caminho] as PackedScene
	var cena := load(caminho) as PackedScene
	_modelos_cache[caminho] = cena
	return cena


# Calcula a altura real do modelo em repouso. A malha é esquelética, mas
# o AABB de repouso já representa o volume que queremos normalizar.
func _normalizar_altura() -> void:
	if _modelo == null:
		return
	var caixa := _aabb_local(_modelo, Transform3D.IDENTITY)
	if caixa.size.y <= 0.001:
		return
	var fator := _altura_alvo / caixa.size.y
	_modelo.scale = Vector3.ONE * fator
	_modelo.position.y = -caixa.position.y * fator


# AABB acumulado das malhas, relativo à raiz do modelo.
func _aabb_local(no: Node, transform_pai: Transform3D) -> AABB:
	var transform := transform_pai
	if no is Node3D:
		transform = transform_pai * (no as Node3D).transform
	var resultado := AABB()
	var tem_caixa := false
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			resultado = transform * malha.mesh.get_aabb()
			tem_caixa = true
	for filho in no.get_children():
		var caixa_filho := _aabb_local(filho, transform)
		if caixa_filho.size == Vector3.ZERO:
			continue
		if not tem_caixa:
			resultado = caixa_filho
			tem_caixa = true
		else:
			resultado = resultado.merge(caixa_filho)
	return resultado


# Troca os materiais originais pelo cel-shading do projeto, mantendo a
# cor de cada superfície (corpo, casco, chifres, olhos etc.).
func _aplicar_cel_shading(tom: Color, tingir: bool) -> void:
	_aplicar_materiais(_modelo, tom, tingir)


func _aplicar_materiais(no: Node, tom: Color, tingir: bool) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			for i in malha.mesh.get_surface_count():
				var original := malha.get_active_material(i)
				var cor := Color.WHITE
				if original is BaseMaterial3D:
					cor = (original as BaseMaterial3D).albedo_color
				elif original is ShaderMaterial:
					var valor: Variant = (original as ShaderMaterial).get_shader_parameter("albedo")
					if valor is Color:
						cor = valor
				if tingir:
					cor = Color(cor.r * tom.r, cor.g * tom.g, cor.b * tom.b, 1.0)
				malha.set_surface_override_material(i, Cfg.criar_material(cor))
	for filho in no.get_children():
		_aplicar_materiais(filho, tom, tingir)


func _configurar_animacoes() -> void:
	if _anim == null:
		return
	_anim.playback_default_blend_time = 0.12
	for nome in _anim.get_animation_list():
		var anim := _anim.get_animation(nome)
		if anim == null:
			continue
		anim.loop_mode = Animation.LOOP_LINEAR if nome in CLIPES_LOOP else Animation.LOOP_NONE


# --- Resolução de clipes ------------------------------------------------

func _primeiro_existente(lista: Array) -> String:
	if _anim == null:
		return ""
	for nome in lista:
		if _anim.has_animation(str(nome)):
			return str(nome)
	return ""


func _resolver_idle() -> String:
	return _primeiro_existente(CLIPES_IDLE)


func _resolver_andar() -> String:
	return _primeiro_existente(CLIPES_ANDAR)


func _resolver_correr() -> String:
	return _primeiro_existente(CLIPES_CORRER)


# O ataque rápido prefere a mordida (Attack); os herbívoros usam
# cabeçada ou coice, na ordem em que o pacote os oferece.
func _resolver_ataque(rapido: bool = false) -> String:
	if _anim == null:
		return ""
	if rapido and _anim.has_animation("Attack"):
		return "Attack"
	return _primeiro_existente(["Attack_Headbutt", "Attack_Kick", "Attack"])


func _resolver_dano() -> String:
	return _primeiro_existente(CLIPES_DANO)


func _resolver_morte() -> String:
	return _primeiro_existente(CLIPES_MORTE)


func _resolver_comer() -> String:
	return _primeiro_existente(CLIPES_COMER)


# --- Controle de animações ---------------------------------------------

func tocar(nome: String, velocidade: float = 1.0, reiniciar: bool = false) -> void:
	if _anim == null or not _anim.has_animation(nome):
		return
	if _nome_atual == nome and not reiniciar:
		return
	_nome_atual = nome
	_velocidade_atual = maxf(0.01, velocidade)
	_anim.play(nome, 0.12, _velocidade_atual)


func tocar_idle() -> void:
	tocar(_resolver_idle())


func tocar_movimento(correndo: bool = false) -> void:
	var nome := _resolver_correr() if correndo else _resolver_andar()
	if nome.is_empty():
		nome = _resolver_andar()
	tocar(nome)


# A velocidade 1.4 acompanha o combate (o mesmo valor usado pelo jogador).
func tocar_ataque(rapido: bool = false) -> void:
	tocar(_resolver_ataque(rapido), 1.4, true)


func tocar_dano() -> void:
	tocar(_resolver_dano(), 1.0, true)


func tocar_morte() -> void:
	tocar(_resolver_morte(), 1.0, true)


func tocar_comer() -> void:
	tocar(_resolver_comer())


# Nomes reais dos clipes, usados pelo combate para esperar a duração certa.
func nome_idle() -> String:
	return _resolver_idle()


func nome_ataque(rapido: bool = false) -> String:
	return _resolver_ataque(rapido)


func nome_dano() -> String:
	return _resolver_dano()


func nome_morte() -> String:
	return _resolver_morte()


func nome_atual() -> String:
	return _nome_atual


# Duração real do clipe. Aceita também os nomes do personagem humanoide
# (Punch_Jab, Hit_Chest, Death01) para o combate funcionar com os dois
# tipos de modelo sem ramificações.
func duracao(nome: String, velocidade: float = 1.0) -> float:
	if _anim == null:
		return 0.0
	var alvo := nome
	if not _anim.has_animation(alvo):
		match nome:
			"Punch_Jab", "Sword_Attack":
				alvo = _resolver_ataque(true)
			"Hit_Chest":
				alvo = _resolver_dano()
			"Death01":
				alvo = _resolver_morte()
			"Idle":
				alvo = _resolver_idle()
			"Walk":
				alvo = _resolver_andar()
			"Sprint", "Gallop":
				alvo = _resolver_correr()
	if not _anim.has_animation(alvo):
		return 0.0
	var anim := _anim.get_animation(alvo)
	if anim == null:
		return 0.0
	return maxf(0.0, anim.length / maxf(0.01, velocidade))


func esperar_animacao(nome: String, velocidade: float = 1.0) -> void:
	var tempo := duracao(nome, velocidade)
	if tempo <= 0.0:
		tempo = 0.25
	await get_tree().create_timer(tempo).timeout


func anim_player() -> AnimationPlayer:
	return _anim


func modelo() -> Node3D:
	return _modelo


func configurado() -> bool:
	return _anim != null


func _criar_fallback() -> void:
	# Fallback mínimo: uma caixa low-poly com cel-shading. Serve apenas
	# para o jogo continuar visível se um GLTF faltar.
	var caixa := MeshInstance3D.new()
	var malha := BoxMesh.new()
	malha.size = Vector3(0.7, 1.2, 1.6)
	caixa.mesh = malha
	caixa.position.y = 0.6
	caixa.material_override = Cfg.criar_material(Color("8a6a4a"))
	add_child(caixa)
