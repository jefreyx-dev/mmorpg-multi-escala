# Preview dos personagens para revisao visual.
#
# Abre uma cena com camera, luz, chao e o modelo escolhido. Troca raca,
# genero e animacao pelo teclado. Serve para comparar o cel-shading da
# referencia entre os corpos e conferir a UAL em cada um.
#
# Controles:
#   A / D ou setas: raca anterior/proxima
#   W / S: animacao anterior/proxima
#   G: troca genero
#   Espaco: pausa/retoma o giro
#   P: salva um PNG em user://preview_personagens.png
#   Esc: sai
#
# Rodar no editor: abrir tests/preview_personagens.tscn e F6.
# Rodar por linha de comando (com janela):
#   godot --path . tests/preview_personagens.tscn -- --screenshot
extends Node3D

const Cfg = preload("res://data/game_config.gd")
const Animado = preload("res://scripts/animated_character.gd")

const RACAS := ["humanos", "elfos", "orcs"]
const GENEROS := ["Masculino", "Feminino"]

var _indice_raca := 0
var _indice_genero := 0
var _indice_animacao := 0
var _pausado := false
var _pivo: Node3D
var _modelo: Node3D
var _rotulo: Label
var _animacao_inicial := ""
var _saida_captura := "user://preview_personagens.png"


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	_ler_argumentos()
	_montar_cena()
	_pivo.rotation.y = 0.35
	_recriar_modelo()
	if not _animacao_inicial.is_empty():
		_tocar_animacao_nome(_animacao_inicial)
	if "--screenshot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(1.2).timeout
		_salvar_captura()
		get_tree().quit()


# Argumentos opcionais depois de "--":
#   --raca=elfos --genero=Feminino --anim=Walk --sem-giro
#   --saida=C:/caminho/preview.png --screenshot
func _ler_argumentos() -> void:
	for argumento in OS.get_cmdline_user_args():
		if argumento.begins_with("--raca="):
			var indice := RACAS.find(argumento.trim_prefix("--raca="))
			if indice >= 0:
				_indice_raca = indice
		elif argumento.begins_with("--genero="):
			var indice_genero := GENEROS.find(argumento.trim_prefix("--genero="))
			if indice_genero >= 0:
				_indice_genero = indice_genero
		elif argumento.begins_with("--anim="):
			_animacao_inicial = argumento.trim_prefix("--anim=")
		elif argumento == "--sem-giro":
			_pausado = true
		elif argumento.begins_with("--saida="):
			_saida_captura = argumento.trim_prefix("--saida=")


func _montar_cena() -> void:
	var ambiente := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a2a38")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8c8e0")
	env.ambient_light_energy = 0.5
	ambiente.environment = env
	add_child(ambiente)

	# O modelo olha para -Z depois do giro de PI. A luz principal entra
	# de frente e de cima, num angulo de 3/4, para as bandas aparecerem.
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-38.0, 140.0, 0.0)
	luz.light_color = Color("fff0d6")
	luz.light_energy = 1.25
	luz.shadow_enabled = true
	add_child(luz)

	var preenchimento := DirectionalLight3D.new()
	preenchimento.rotation_degrees = Vector3(-25.0, -40.0, 0.0)
	preenchimento.light_color = Color("a8c8ff")
	preenchimento.light_energy = 0.35
	add_child(preenchimento)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.1, -2.0)
	add_child(camera)
	camera.look_at(Vector3(0.0, 1.0, 0.0), Vector3.UP)
	camera.current = true

	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(12.0, 12.0)
	chao.mesh = plano
	chao.material_override = Cfg.criar_material(Color("3a3a4a"))
	chao.position.y = -0.01
	add_child(chao)

	_pivo = Node3D.new()
	add_child(_pivo)

	_rotulo = Label.new()
	_rotulo.position = Vector2(18.0, 16.0)
	_rotulo.add_theme_font_size_override("font_size", 18)
	_rotulo.add_theme_color_override("font_color", Color("fff2c8"))
	_rotulo.add_theme_color_override("font_outline_color", Color("1a1020"))
	_rotulo.add_theme_constant_override("outline_size", 5)
	add_child(_rotulo)


func _recriar_modelo() -> void:
	if _modelo != null:
		_modelo.queue_free()
		_modelo = null
	var componente := Animado.new()
	componente.name = "AnimadoPreview"
	_pivo.add_child(componente)
	if not componente.configurar_raca(RACAS[_indice_raca], GENEROS[_indice_genero], 1.0):
		_rotulo.text = "Falha ao carregar %s" % RACAS[_indice_raca]
		return
	_modelo = componente
	var ap := componente.anim_player()
	var lista: Array = []
	if ap != null:
		lista = ap.get_animation_list()
	var indice_idle := lista.find("Idle")
	_indice_animacao = indice_idle if indice_idle >= 0 else 0
	if ap != null and not lista.is_empty():
		ap.play(str(lista[_indice_animacao]), 0.12)
	_atualizar_rotulo()


func _atualizar_rotulo() -> void:
	var clipe := "sem animacao"
	var ap := _modelo.call("anim_player") as AnimationPlayer
	if ap != null and not ap.get_animation_list().is_empty():
		var lista := ap.get_animation_list()
		_indice_animacao = clampi(_indice_animacao, 0, lista.size() - 1)
		clipe = str(lista[_indice_animacao])
		var atual := str(_modelo.call("nome_atual"))
		if not atual.is_empty():
			clipe = atual
	_rotulo.text = "%s / %s\nAnimacao: %s\nA/D raca  W/S anim  G genero  P screenshot" % [
		RACAS[_indice_raca], GENEROS[_indice_genero], clipe
	]


func _process(delta: float) -> void:
	if not _pausado:
		_pivo.rotation.y += delta * 0.35


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_A, KEY_LEFT:
			_indice_raca = (_indice_raca + RACAS.size() - 1) % RACAS.size()
			_recriar_modelo()
		KEY_D, KEY_RIGHT:
			_indice_raca = (_indice_raca + 1) % RACAS.size()
			_recriar_modelo()
		KEY_G:
			_indice_genero = (_indice_genero + 1) % GENEROS.size()
			_recriar_modelo()
		KEY_W, KEY_UP:
			_trocar_animacao(-1)
		KEY_S, KEY_DOWN:
			_trocar_animacao(1)
		KEY_SPACE:
			_pausado = not _pausado
		KEY_P:
			_salvar_captura()
		KEY_ESCAPE:
			get_tree().quit()


func _tocar_animacao_nome(nome: String) -> void:
	if _modelo == null:
		return
	var ap := _modelo.call("anim_player") as AnimationPlayer
	if ap == null:
		return
	var lista := ap.get_animation_list()
	var indice := lista.find(nome)
	if indice < 0:
		return
	_indice_animacao = indice
	ap.play(str(lista[_indice_animacao]), 0.12)
	_atualizar_rotulo()


func _trocar_animacao(passo: int) -> void:
	if _modelo == null:
		return
	var ap := _modelo.call("anim_player") as AnimationPlayer
	if ap == null:
		return
	var lista := ap.get_animation_list()
	if lista.is_empty():
		return
	_indice_animacao = posmod(_indice_animacao + passo, lista.size())
	ap.play(str(lista[_indice_animacao]), 0.12)
	_atualizar_rotulo()


func _salvar_captura() -> void:
	await RenderingServer.frame_post_draw
	var imagem := get_viewport().get_texture().get_image()
	if imagem == null:
		push_warning("Nao foi possivel capturar a tela")
		return
	var caminho := _saida_captura
	var erro := imagem.save_png(caminho)
	if erro == OK:
		print("Screenshot salvo em ", ProjectSettings.globalize_path(caminho))
	else:
		push_warning("Erro ao salvar screenshot: %d" % erro)
