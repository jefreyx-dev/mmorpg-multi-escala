# Mapa galáctico e rota ao núcleo (Marco 27).
# Cena de navegação da Fase 3: mostra o planeta inicial, as paradas e o
# núcleo, traça a rota e anima a viagem. O Supremo é uma entidade do mundo,
# não jogável: não há modo administrador nem controle do Supremo aqui.
extends Control

const Nave = preload("res://scripts/ship_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const Desafios = preload("res://scripts/desafio_system.gd")
const CENA_VOO := "res://scenes/ShipFlight.tscn"
const CENA_COMBATE := "res://scenes/Combat.tscn"

const COR_FUNDO := Color(0.004, 0.006, 0.016)
const COR_ROTA := Color(0.45, 0.65, 0.85, 0.55)
const COR_ROTA_ATIVA := Color("8fe3ff")
const COR_NUCLEO := Color("ffd23f")
const COR_PLANETA := Color("6fc3ff")
const COR_NO := Color(0.78, 0.85, 0.92)
const TAMANHO_BOTAO := Vector2(168.0, 36.0)
const TAMANHO_NUCLEO := Vector2(200.0, 42.0)

var personagem: Dictionary = {}
var dados_galaxia: Dictionary = {}
var _nos: Dictionary = {}
var _rota: Array = []
var _botoes: Dictionary = {}
var _selecionado := ""
var _rota_tracada := false
var _viagem_em_andamento := false
var _progresso := 0.0
var _tempo_viagem := 6.0
var _bloqueado := false

var _painel: PanelContainer
var _rotulo_titulo: Label
var _rotulo_subtitulo: Label
var _rotulo_detalhe: Label
var _rotulo_rota: Label
var _rotulo_status: Label
var _barra_viagem: ProgressBar
var _botao_tracar: Button
var _botao_viajar: Button
var _botao_supremo: Button
var _botao_observatorio: Button
var _botao_voltar: Button


func _ready() -> void:
	personagem = SaveSystem.carregar()
	Nave.normalizar_personagem(personagem)
	dados_galaxia = Nave.carregar_galaxia()
	_nos = Nave.nos_galaxia(dados_galaxia)
	_rota = Nave.rota_nucleo(dados_galaxia)
	_tempo_viagem = maxf(1.0, Nave.regra_galaxia(dados_galaxia, "tempo_viagem", 6.0))
	_criar_ui()
	resized.connect(_ao_redimensionar)
	_ao_redimensionar()
	if personagem.is_empty() or not Nave.pode_abrir_mapa(personagem):
		_bloqueado = true
		_mostrar_bloqueio()
		return
	_selecionar_no("nucleo")
	_atualizar_botao_supremo()


func _criar_ui() -> void:
	_rotulo_titulo = Label.new()
	_rotulo_titulo.text = Nave.texto_galaxia(dados_galaxia, "titulo")
	_rotulo_titulo.add_theme_font_size_override("font_size", 30)
	_rotulo_titulo.add_theme_color_override("font_color", COR_NUCLEO)
	add_child(_rotulo_titulo)

	_rotulo_subtitulo = Label.new()
	_rotulo_subtitulo.text = Nave.texto_galaxia(dados_galaxia, "subtitulo")
	_rotulo_subtitulo.add_theme_font_size_override("font_size", 16)
	_rotulo_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_rotulo_subtitulo)

	_painel = PanelContainer.new()
	add_child(_painel)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 14)
	margem.add_theme_constant_override("margin_right", 14)
	margem.add_theme_constant_override("margin_top", 14)
	margem.add_theme_constant_override("margin_bottom", 14)
	_painel.add_child(margem)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	margem.add_child(caixa)

	var titulo_painel := Label.new()
	titulo_painel.text = "Rota ao núcleo"
	titulo_painel.add_theme_font_size_override("font_size", 20)
	caixa.add_child(titulo_painel)

	_rotulo_detalhe = Label.new()
	_rotulo_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_detalhe.custom_minimum_size = Vector2(0.0, 130.0)
	caixa.add_child(_rotulo_detalhe)

	_rotulo_rota = Label.new()
	_rotulo_rota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(_rotulo_rota)

	_botao_tracar = Button.new()
	_botao_tracar.text = "Traçar rota"
	_botao_tracar.pressed.connect(_tracar_rota)
	caixa.add_child(_botao_tracar)

	_botao_viajar = Button.new()
	_botao_viajar.text = "Viajar ao núcleo"
	_botao_viajar.disabled = true
	_botao_viajar.pressed.connect(_iniciar_viagem)
	caixa.add_child(_botao_viajar)

	# Marco 28B: no núcleo, o Deus pode enfrentar o Supremo na prova de
	# resistência. O botão só libera depois que a nave chega ao núcleo.
	_botao_supremo = Button.new()
	_botao_supremo.text = "Enfrentar o Supremo no núcleo"
	_botao_supremo.disabled = true
	_botao_supremo.pressed.connect(_ao_enfrentar_supremo)
	caixa.add_child(_botao_supremo)

	# Marcos 58–60: em vez de uma nave, a Fase 3 ganha o Observatório de Aether,
	# uma fantasia medieval de gestão de planetas, fé e terraformação.
	_botao_observatorio = Button.new()
	_botao_observatorio.text = "Abrir Observatório de Aether"
	_botao_observatorio.pressed.connect(_ao_abrir_observatorio)
	caixa.add_child(_botao_observatorio)

	_barra_viagem = ProgressBar.new()
	_barra_viagem.min_value = 0.0
	_barra_viagem.max_value = 100.0
	_barra_viagem.value = 0.0
	_barra_viagem.visible = false
	caixa.add_child(_barra_viagem)

	_rotulo_status = Label.new()
	_rotulo_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_status.text = Nave.texto_galaxia(dados_galaxia, "selecionar")
	caixa.add_child(_rotulo_status)

	_botao_voltar = Button.new()
	_botao_voltar.text = "Voltar ao voo (Esc)"
	_botao_voltar.pressed.connect(_voltar_ao_voo)
	caixa.add_child(_botao_voltar)

	for id in _nos.keys():
		_criar_botao_no(str(id))


func _criar_botao_no(id: String) -> void:
	var no: Dictionary = _nos[id]
	var botao := Button.new()
	botao.text = str(no.get("nome", id))
	botao.tooltip_text = str(no.get("descricao", ""))
	botao.focus_mode = Control.FOCUS_NONE
	var tipo := str(no.get("tipo", "rota"))
	var tamanho := TAMANHO_NUCLEO if tipo == "nucleo" else TAMANHO_BOTAO
	botao.custom_minimum_size = tamanho
	botao.size = tamanho
	var cor := COR_NUCLEO if tipo == "nucleo" else (COR_PLANETA if tipo == "planeta" else COR_NO)
	botao.add_theme_color_override("font_color", cor)
	botao.pressed.connect(_selecionar_no.bind(id))
	add_child(botao)
	_botoes[id] = botao


func _ao_redimensionar() -> void:
	var tela := _tamanho_tela()
	if _rotulo_titulo != null:
		_rotulo_titulo.position = Vector2(40.0, 20.0)
		_rotulo_titulo.size = Vector2(maxf(200.0, tela.x - 80.0), 38.0)
	if _rotulo_subtitulo != null:
		_rotulo_subtitulo.position = Vector2(40.0, 56.0)
		_rotulo_subtitulo.size = Vector2(maxf(240.0, tela.x - 420.0), 46.0)
	if _painel != null:
		_painel.position = Vector2(maxf(0.0, tela.x - 340.0), 60.0)
		_painel.size = Vector2(300.0, maxf(400.0, tela.y - 120.0))
	for id in _botoes.keys():
		var botao: Button = _botoes[id]
		botao.position = _posicao_no(str(id)) - botao.size * 0.5
	queue_redraw()


func _tamanho_tela() -> Vector2:
	var tela := size
	if tela.x <= 0.0 or tela.y <= 0.0:
		tela = get_viewport_rect().size
	return tela


func _area_mapa() -> Rect2:
	var tela := _tamanho_tela()
	var largura := maxf(520.0, tela.x - 420.0)
	var altura := maxf(360.0, tela.y - 130.0)
	return Rect2(40.0, 110.0, largura, altura)


func _posicao_no(id: String) -> Vector2:
	var no: Dictionary = _nos.get(id, {})
	var area := _area_mapa()
	return area.position + Vector2(
		clampf(float(no.get("x", 0.5)), 0.0, 1.0) * area.size.x,
		clampf(float(no.get("y", 0.5)), 0.0, 1.0) * area.size.y
	)


func _posicao_na_rota(t: float) -> Vector2:
	if _rota.size() < 2:
		return Vector2.ZERO
	var total := _rota.size() - 1
	var valor := clampf(t, 0.0, 1.0) * float(total)
	var indice := mini(int(valor), total - 1)
	var local := valor - float(indice)
	var a := _posicao_no(str(_rota[indice]))
	var b := _posicao_no(str(_rota[indice + 1]))
	return a.lerp(b, local)


func _draw() -> void:
	var tela := _tamanho_tela()
	draw_rect(Rect2(Vector2.ZERO, tela), COR_FUNDO)
	var area := _area_mapa()
	_desenhar_estrelas(area)
	_desenhar_rota()
	if _selecionado != "":
		draw_circle(_posicao_no(_selecionado), 24.0, Color(1.0, 1.0, 1.0, 0.12))
	if _progresso > 0.0:
		var pos := _posicao_na_rota(_progresso)
		draw_circle(pos, 8.0, COR_NUCLEO)
		draw_circle(pos, 15.0, Color(1.0, 0.82, 0.25, 0.18))


func _desenhar_estrelas(area: Rect2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	for i in 240:
		var pos := area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y)
		var raio := rng.randf_range(0.6, 2.0)
		var brilho := rng.randf_range(0.25, 0.9)
		draw_circle(pos, raio, Color(0.8, 0.9, 1.0, brilho))


func _desenhar_rota() -> void:
	if _rota.size() < 2:
		return
	for i in range(_rota.size() - 1):
		var a := _posicao_no(str(_rota[i]))
		var b := _posicao_no(str(_rota[i + 1]))
		if _rota_tracada or _viagem_em_andamento:
			draw_line(a, b, COR_ROTA_ATIVA, 3.0, true)
		else:
			draw_dashed_line(a, b, COR_ROTA, 2.0, 10.0, true)


func _selecionar_no(id: String) -> void:
	if not _nos.has(id):
		return
	_selecionado = id
	var no: Dictionary = _nos[id]
	var tipo := str(no.get("tipo", "rota"))
	var rotulo_tipo := "Núcleo" if tipo == "nucleo" else ("Planeta" if tipo == "planeta" else "Parada")
	_rotulo_detalhe.text = "%s\n\n%s\n\nTipo: %s" % [
		str(no.get("nome", id)), str(no.get("descricao", "")), rotulo_tipo
	]
	if tipo == "nucleo":
		_atualizar_botao_supremo()
	queue_redraw()


func _tracar_rota() -> void:
	if _viagem_em_andamento or _rota.size() < 2:
		return
	_rota_tracada = true
	_botao_viajar.disabled = false
	_botao_tracar.disabled = true
	_rotulo_rota.text = Nave.texto_galaxia(dados_galaxia, "rota_pronta") % (_rota.size() - 1)
	_rotulo_status.text = "Rota pronta. Pressione Viajar ao núcleo."
	queue_redraw()


func _iniciar_viagem() -> void:
	if not _rota_tracada or _viagem_em_andamento:
		return
	_viagem_em_andamento = true
	_progresso = 0.0
	_barra_viagem.visible = true
	_barra_viagem.value = 0.0
	_botao_tracar.disabled = true
	_botao_viajar.disabled = true
	_rotulo_status.text = "Viagem em andamento..."
	queue_redraw()


func _process(delta: float) -> void:
	if not _viagem_em_andamento:
		return
	_progresso = minf(1.0, _progresso + delta / _tempo_viagem)
	_barra_viagem.value = _progresso * 100.0
	queue_redraw()
	if _progresso >= 1.0:
		_concluir_viagem()


func _concluir_viagem() -> void:
	_viagem_em_andamento = false
	_rota_tracada = false
	_progresso = 1.0
	_barra_viagem.value = 100.0
	Nave.registrar_rota(personagem, "nucleo", int(Time.get_unix_time_from_system()))
	SaveSystem.salvar(personagem)
	_rotulo_status.text = Nave.texto_galaxia(dados_galaxia, "chegada")
	_rotulo_rota.text = "Núcleo alcançado."
	_botao_tracar.disabled = false
	_botao_viajar.disabled = true
	_atualizar_botao_supremo()
	queue_redraw()


func _atualizar_botao_supremo() -> void:
	if _botao_supremo == null:
		return
	var checagem := Desafios.config_encontro_nucleo(
		personagem, Time.get_unix_time_from_system()
	)
	_botao_supremo.disabled = not bool(checagem.get("ok", false))
	_botao_supremo.tooltip_text = str(checagem.get("texto", ""))


func _ao_abrir_observatorio() -> void:
	if personagem.is_empty():
		return
	SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file("res://scenes/CosmosManagement.tscn")


func _ao_enfrentar_supremo() -> void:
	if personagem.is_empty():
		return
	var checagem := Desafios.config_encontro_nucleo(
		personagem, Time.get_unix_time_from_system()
	)
	if not bool(checagem.get("ok", false)):
		_rotulo_status.text = str(checagem.get("texto", ""))
		return
	var config_variant: Variant = checagem.get("config", {})
	if not config_variant is Dictionary:
		return
	get_tree().set_meta("config_encontro", config_variant)
	SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file(CENA_COMBATE)


func _mostrar_bloqueio() -> void:
	if _rotulo_status != null:
		_rotulo_status.text = Nave.texto_galaxia(dados_galaxia, "bloqueada")
	if _botao_tracar != null:
		_botao_tracar.disabled = true
	if _botao_viajar != null:
		_botao_viajar.disabled = true


func _unhandled_input(evento: InputEvent) -> void:
	var tecla := evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	if tecla.keycode == KEY_ESCAPE or tecla.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_voltar_ao_voo()
	elif tecla.keycode == KEY_ENTER or tecla.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		if _viagem_em_andamento:
			return
		if _rota_tracada:
			_iniciar_viagem()
		else:
			_tracar_rota()


func _voltar_ao_voo() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(CENA_VOO)
