class_name MobVisual
extends Node3D
## Controla as animações visuais de um mob (animal/inimigo).
## Usa as animações do modelo (AnimationPlayer) quando existirem e,
## se não existirem, cria movimentos simples por código (Tween).
##
## Extensões do projeto:
## - visual_scale/tint aplicam o tamanho e a cor do mob;
## - facing_forward descreve para onde o modelo "olha" no arquivo original
##   (os Quaternius e os inimigos novos olham para +Z; o jogo usa -Z);
## - apply_cel_shading aplica o shader de cel-shading do projeto.

signal animation_finished(kind: String)

@export var model_root: Node3D                       # nó do modelo (filho)
@export var anim_player_path: NodePath               # opcional: caminho do AnimationPlayer
@export var anim_names := {}                         # mapeamento do JSON: {"idle": "Idle", ...}
@export var lunge_distance: float = 0.8              # quanto avança ao atacar (se for por código)
@export var facing_forward: Vector3 = Vector3.FORWARD # frente local do modelo (-Z no Godot)
@export var face_target_on_attack: bool = false      # vira o mob para o alvo ao atacar

# Extensões visuais do projeto.
@export var visual_scale: float = 1.0                # escala aplicada ao modelo
@export var tint: Color = Color.WHITE                # cor de tingimento (multiplica o albedo)
@export var use_tint: bool = false                   # liga/desliga o tingimento
@export var apply_cel_shading: bool = true           # aplica o shader do projeto
@export var outline_width: float = 0.018             # largura do contorno no mundo
@export var velocidade_ataque: float = 1.0           # multiplicador do clipe de ataque

# Palavras-chave (minúsculas) para achar a animação pelo nome, se não houver mapeamento.
const KEYWORDS := {
	"idle": ["idle", "stand", "breath"],
	"attack": ["attack", "bite", "claw", "slash", "swipe"],
	"hit": ["hit", "hurt", "damage", "react"],
	"defend": ["defend", "guard", "block", "howl", "scare"],
	"death": ["death", "die", "dead", "fall"],
}

const Cfg = preload("res://data/game_config.gd")

var _player: AnimationPlayer
var _anim_cache := {}
var _base_pos: Vector3
var _base_rot: Vector3
var _base_scale: Vector3
var _is_dead := false
var _pronto := false
# Guarda a transformação original do modelo para reaplicar a configuração
# sem acumular rotação/escala quando o mob é reconfigurado.
var _modelo_escala_original := Vector3.ONE
var _modelo_rotacao_original := Vector3.ZERO
var _frente_nativa := Vector3.FORWARD


func _ready() -> void:
	if model_root == null and get_child_count() > 0:
		model_root = get_child(0) as Node3D
	if model_root == null:
		push_warning("MobVisual sem modelo: %s" % name)
		return
	_modelo_escala_original = model_root.scale
	_modelo_rotacao_original = model_root.rotation
	_frente_nativa = facing_forward
	_aplicar_configuracao()
	_player = _find_player()
	_cache_animations()
	play_idle()
	_pronto = true


# Aplica escala, direção, tingimento e cel-shading. Pode ser chamada antes
# de entrar na árvore (o _ready faz o trabalho) ou depois, para reconfigurar.
func _aplicar_configuracao() -> void:
	if model_root == null:
		return
	model_root.scale = _modelo_escala_original * visual_scale
	model_root.rotation = _modelo_rotacao_original
	_aplicar_direcao_modelo()
	if apply_cel_shading:
		_aplicar_cel_shading()
	_base_pos = model_root.position
	_base_rot = model_root.rotation
	_base_scale = model_root.scale


# Recebe os dados do mob_visuals.json e a cor do mob. Deve ser chamada
# antes de add_child(); se o nó já estiver na árvore, reaplica na hora.
func configurar_visual(dados: Dictionary, cor_mob: Color = Color.WHITE) -> void:
	var anims: Variant = dados.get("animations", {})
	if anims is Dictionary:
		anim_names = (anims as Dictionary).duplicate()
	visual_scale = float(dados.get("scale", 1.0))
	facing_forward = MobVisuals.facing_para(dados.get("facing_forward", "-Z"))
	_frente_nativa = facing_forward
	# "tint" vazio significa "manter as cores originais do modelo".
	var texto_tint := str(dados.get("tint", "__manter__"))
	if texto_tint == "__manter__":
		if cor_mob != Color.WHITE:
			tint = cor_mob
			use_tint = true
	elif texto_tint == "":
		use_tint = false
	elif Color.html_is_valid(texto_tint):
		tint = Color(texto_tint)
		use_tint = true
	if _pronto:
		_aplicar_configuracao()
		_cache_animations()
		play_idle()


# Gira o modelo para a frente nativa dele coincidir com -Z do projeto.
# Ex.: os modelos Quaternius olham para +Z, então recebem um giro de PI.
func _aplicar_direcao_modelo() -> void:
	var frente := _frente_nativa
	frente.y = 0.0
	if frente.length() < 0.001:
		frente = Vector3.FORWARD
	var angulo_modelo := atan2(frente.x, frente.z)
	var angulo_alvo := atan2(Vector3.FORWARD.x, Vector3.FORWARD.z)
	model_root.rotation.y += angulo_alvo - angulo_modelo
	facing_forward = Vector3.FORWARD


# Troca os materiais originais pelo cel-shading do projeto. Mantém a
# textura pintada à mão quando o modelo tem uma, tingindo pelo albedo.
func _aplicar_cel_shading() -> void:
	_aplicar_materiais(model_root)


func _aplicar_materiais(no: Node) -> void:
	if no is MeshInstance3D:
		var malha := no as MeshInstance3D
		if malha.mesh != null:
			# A escala usada no contorno é a escala final do modelo na
			# árvore do MobVisual (sem a escala do combate, que é aplicada
			# depois no nó raiz).
			var escala := maxf(0.01, absf(model_root.scale.y))
			for i in malha.mesh.get_surface_count():
				var original := malha.get_active_material(i)
				var cor := Color.WHITE
				var textura: Texture2D = null
				if original is BaseMaterial3D:
					cor = (original as BaseMaterial3D).albedo_color
					textura = (original as BaseMaterial3D).albedo_texture
				elif original is ShaderMaterial:
					var valor: Variant = (original as ShaderMaterial).get_shader_parameter("albedo")
					if valor is Color:
						cor = valor
				if use_tint:
					cor = Color(cor.r * tint.r, cor.g * tint.g, cor.b * tint.b, 1.0)
				var material := Cfg.criar_material_modelo(cor, escala, textura)
				# A largura do contorno é ajustada por material; o helper
				# usa a escala para manter o traço constante no mundo.
				if material.next_pass is ShaderMaterial:
					(material.next_pass as ShaderMaterial).set_shader_parameter(
						"largura", outline_width / escala)
				malha.set_surface_override_material(i, material)
	for filho in no.get_children():
		_aplicar_materiais(filho)


func _find_player() -> AnimationPlayer:
	if anim_player_path != NodePath() and has_node(anim_player_path):
		return get_node(anim_player_path) as AnimationPlayer
	if model_root == null:
		return null
	return model_root.find_child("AnimationPlayer", true, false) as AnimationPlayer


# Descobre qual animação do modelo corresponde a cada ação.
func _cache_animations() -> void:
	_anim_cache.clear()
	if _player == null:
		return
	var names := _player.get_animation_list()
	for kind in KEYWORDS.keys():
		# 1) nome vindo do mapeamento do JSON
		var mapped: String = str(anim_names.get(kind, ""))
		if mapped != "" and _player.has_animation(mapped):
			_anim_cache[kind] = StringName(mapped)
			continue
		# 2) busca por palavras-chave
		for n in names:
			var low := String(n).to_lower()
			if kind == "hit" and low.contains("attack"):
				continue
			for k in KEYWORDS[kind]:
				if low.contains(k):
					_anim_cache[kind] = n
					break
			if _anim_cache.has(kind):
				break
	# Variante rápida opcional (humanoides usam Punch_Jab no combate,
	# como antes dos modelos animados; os animais não precisam).
	var rapido := str(anim_names.get("attack_rapido", ""))
	if rapido != "" and _player.has_animation(rapido):
		_anim_cache["attack_rapido"] = StringName(rapido)


func _has(kind: String) -> bool:
	return _player != null and _anim_cache.has(kind)


func _reset_pose() -> void:
	if model_root == null:
		return
	model_root.position = _base_pos
	model_root.rotation = _base_rot
	model_root.scale = _base_scale


func play_idle() -> void:
	if _is_dead:
		return
	_reset_pose()
	if _has("idle"):
		_player.get_animation(_anim_cache["idle"]).loop_mode = Animation.LOOP_LINEAR
		_player.play(_anim_cache["idle"])


# Toca uma animação do modelo e espera terminar. "velocidade" permite
# acelerar golpes rápidos sem mudar o clipe mapeado no JSON.
func _play_and_wait(kind: String, velocidade: float = 1.0) -> void:
	var anim_name: StringName = _anim_cache[kind]
	_player.get_animation(anim_name).loop_mode = Animation.LOOP_NONE
	_player.play(anim_name, 0.12, maxf(0.01, velocidade))
	await _player.animation_finished


# Direção (no mundo, plana) até o alvo, ou a frente do mob se não houver alvo.
func _dir_world(target: Node3D) -> Vector3:
	var dir := -global_transform.basis.z
	if target != null:
		dir = target.global_position - global_position
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD


# ATAQUE. "velocidade" é opcional: o combate usa 1.4 nos golpes rápidos
# do inimigo para o turno continuar ágil como antes. "rapido" escolhe a
# variante attack_rapido do JSON quando o modelo tiver uma (Punch_Jab).
func play_attack(target: Node3D = null, velocidade: float = 0.0,
		rapido: bool = false) -> void:
	if _is_dead:
		return
	_reset_pose()
	if face_target_on_attack and target != null:
		var d := _dir_world(target)
		look_at(global_position + d, Vector3.UP)
	var kind := "attack_rapido" if rapido and _has("attack_rapido") else "attack"
	if _has(kind):
		var speed := velocidade_ataque if velocidade <= 0.0 else velocidade
		await _play_and_wait(kind, speed)
	else:
		# Por código: recua um pouco (preparo), avança rápido e volta.
		var local_dir := global_transform.basis.inverse() * _dir_world(target)
		var tw := create_tween()
		tw.tween_property(model_root, "position", _base_pos - local_dir * 0.3, 0.12)
		tw.tween_property(model_root, "position", _base_pos + local_dir * lunge_distance, 0.10)
		tw.tween_property(model_root, "position", _base_pos, 0.18)
		await tw.finished
	play_idle()
	animation_finished.emit("attack")


# RECEBER DANO (reação ao golpe)
func play_hit() -> void:
	if _is_dead:
		return
	_reset_pose()
	if _has("hit"):
		await _play_and_wait("hit")
	else:
		var back := -facing_forward
		var tw := create_tween().set_parallel(true)
		tw.tween_property(model_root, "position", _base_pos + back * 0.3, 0.07)
		tw.tween_property(model_root, "scale", _base_scale * Vector3(1.08, 0.9, 1.08), 0.07)
		await tw.finished
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(model_root, "position", _base_pos, 0.15)
		tw2.tween_property(model_root, "scale", _base_scale, 0.15)
		await tw2.finished
	play_idle()
	animation_finished.emit("hit")


# DEFESA (postura defensiva)
func play_defend() -> void:
	if _is_dead:
		return
	_reset_pose()
	if _has("defend"):
		await _play_and_wait("defend")
	else:
		# Por código: abaixa, recua levemente e segura a postura por um instante.
		var back := -facing_forward
		var tw := create_tween().set_parallel(true)
		tw.tween_property(model_root, "scale", _base_scale * Vector3(1.05, 0.85, 1.05), 0.12)
		tw.tween_property(model_root, "position", _base_pos + back * 0.25, 0.12)
		await tw.finished
		await get_tree().create_timer(0.5).timeout
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(model_root, "scale", _base_scale, 0.15)
		tw2.tween_property(model_root, "position", _base_pos, 0.15)
		await tw2.finished
	play_idle()
	animation_finished.emit("defend")


# MORTE (mantém a pose final; não volta ao idle)
func play_death() -> void:
	if _is_dead:
		return
	_is_dead = true
	_reset_pose()
	if _has("death"):
		await _play_and_wait("death")
	else:
		# Por código: tomba de lado e afunda um pouco.
		var tw := create_tween().set_parallel(true)
		tw.tween_property(model_root, "rotation:z", _base_rot.z + deg_to_rad(90.0), 0.5) \
			.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(model_root, "position:y", _base_pos.y - 0.15, 0.5)
		await tw.finished
	animation_finished.emit("death")


# Nomes reais dos clipes, úteis para testes e para depuração.
func nome_animacao(kind: String) -> String:
	return str(_anim_cache.get(kind, ""))


func esta_morto() -> bool:
	return _is_dead


func anim_player() -> AnimationPlayer:
	return _player
