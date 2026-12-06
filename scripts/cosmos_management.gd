# Marcos 58–60: painel do Observatório de Aether.
# Fantasia medieval de gestão cósmica: constelações, fé, terraformação e vida.
# A cena é autônoma (carrega e salva o personagem) e volta ao mapa de
# constelações existente. Nada aqui depende de nave espacial.
extends Control

const Cosmos = preload("res://scripts/cosmos_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

const CENA_MAPA := "res://scenes/GalaxyMap.tscn"
const COR_FUNDO := Color(0.035, 0.045, 0.075)
const COR_PAINEL := Color(0.075, 0.09, 0.13, 0.96)
const COR_DOURADA := Color("e7c56b")

var personagem: Dictionary = {}
var dados_cosmos: Dictionary = {}
var rotulo_recursos: Label
var rotulo_mensagem: Label
var rotulo_resumo: Label
var lista_planetas: VBoxContainer
var campo_nome: LineEdit
var botao_criar: Button


func _ready() -> void:
	dados_cosmos = Cosmos.carregar_dados()
	personagem = SaveSystem.carregar()
	_construir_fundo()
	_construir_interface()
	if personagem.is_empty():
		rotulo_mensagem.text = str(dados_cosmos.get("textos", {}).get(
			"sem_personagem", "Nenhum personagem salvo."
		))
		botao_criar.disabled = true
		campo_nome.editable = false
		return
	Cosmos.normalizar_personagem(personagem, dados_cosmos)
	var ciclo := Cosmos.atualizar(personagem, Time.get_unix_time_from_system(), dados_cosmos)
	if bool(ciclo.get("ok", false)):
		SaveSystem.salvar(personagem)
	_atualizar()


func _construir_fundo() -> void:
	var fundo := ColorRect.new()
	fundo.color = COR_FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var brilho := ColorRect.new()
	brilho.color = Color(0.10, 0.14, 0.22, 0.45)
	brilho.position = Vector2(0.0, 0.0)
	brilho.size = Vector2(6000.0, 2.0)
	add_child(brilho)


func _construir_interface() -> void:
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 22)
	margem.add_theme_constant_override("margin_bottom", 22)
	add_child(margem)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = str(dados_cosmos.get("textos", {}).get("titulo", "Observatório de Aether"))
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", COR_DOURADA)
	coluna.add_child(titulo)

	var subtitulo := Label.new()
	subtitulo.text = str(dados_cosmos.get("textos", {}).get(
		"subtitulo", "Governar o cosmos por constelações, fé e terra."
	))
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitulo.add_theme_color_override("font_color", Color("b9c6d8"))
	coluna.add_child(subtitulo)

	rotulo_recursos = Label.new()
	rotulo_recursos.add_theme_font_size_override("font_size", 18)
	rotulo_recursos.add_theme_color_override("font_color", Color("9fe6b0"))
	coluna.add_child(rotulo_recursos)

	var separador := HSeparator.new()
	coluna.add_child(separador)

	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var conteudo := VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 10)
	rolagem.add_child(conteudo)

	rotulo_resumo = Label.new()
	rotulo_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_resumo.add_theme_color_override("font_color", Color("cfd8e6"))
	conteudo.add_child(rotulo_resumo)

	lista_planetas = VBoxContainer.new()
	lista_planetas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_planetas.add_theme_constant_override("separation", 8)
	conteudo.add_child(lista_planetas)

	var linha_criar := HBoxContainer.new()
	linha_criar.add_theme_constant_override("separation", 8)
	campo_nome = LineEdit.new()
	campo_nome.placeholder_text = "Nome do novo planeta"
	campo_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_criar.add_child(campo_nome)
	botao_criar = Button.new()
	botao_criar.text = "Semear planeta (%d fé + %d ouro)" % [
		roundi(Cosmos.regra(dados_cosmos, "custo_criar_fe", 40.0)),
		roundi(Cosmos.regra(dados_cosmos, "custo_criar_ouro", 200.0)),
	]
	botao_criar.pressed.connect(_ao_criar_planeta)
	linha_criar.add_child(botao_criar)
	conteudo.add_child(linha_criar)

	rotulo_mensagem = Label.new()
	rotulo_mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_mensagem.add_theme_color_override("font_color", Color("ffe1a8"))
	coluna.add_child(rotulo_mensagem)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	var voltar := Button.new()
	voltar.text = str(dados_cosmos.get("textos", {}).get("voltar", "Voltar"))
	voltar.pressed.connect(_voltar)
	rodape.add_child(voltar)
	coluna.add_child(rodape)


func _atualizar() -> void:
	if personagem.is_empty():
		return
	rotulo_recursos.text = Cosmos.recursos_texto(personagem, dados_cosmos)
	rotulo_resumo.text = Cosmos.texto_painel(personagem, dados_cosmos)
	for filho in lista_planetas.get_children():
		lista_planetas.remove_child(filho)
		filho.queue_free()
	for planeta in Cosmos.planetas(personagem):
		if planeta is Dictionary:
			lista_planetas.add_child(_criar_cartao(planeta))
	botao_criar.disabled = Cosmos.planetas_vivos(personagem).size() >= int(
		Cosmos.regra(dados_cosmos, "planetas_max", 9.0)
	)


func _criar_cartao(planeta: Dictionary) -> Control:
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_PAINEL
	estilo.border_color = Color(str(planeta.get("cor", "9fbf72")))
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(8)
	painel.add_theme_stylebox_override("panel", estilo)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_top", 10)
	margem.add_theme_constant_override("margin_bottom", 10)
	painel.add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 5)
	margem.add_child(coluna)

	var destruido := bool(planeta.get("destruido", false))
	var titulo := Label.new()
	titulo.text = "%s — %s%s" % [
		str(planeta.get("nome", "Planeta")), str(planeta.get("bioma_nome", "Planície")),
		" (desfeito)" if destruido else "",
	]
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", Color(str(planeta.get("cor", "9fbf72"))))
	coluna.add_child(titulo)

	if destruido:
		var vazio := Label.new()
		vazio.text = "Restam apenas as cinzas e a memória da fé."
		vazio.add_theme_color_override("font_color", Color("9a9a9a"))
		coluna.add_child(vazio)
		return painel

	var stats := Label.new()
	stats.text = "Temperatura %d°C  |  Umidade %d%%  |  Vida %d  |  População %d  |  Fé local %d" % [
		roundi(float(planeta.get("temperatura", 18.0))),
		roundi(float(planeta.get("umidade", 50.0))),
		roundi(float(planeta.get("vida", 0.0))),
		roundi(float(planeta.get("populacao", 0.0))),
		roundi(float(planeta.get("fe", 0.0))),
	]
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(stats)

	var id := str(planeta.get("id", ""))
	var botoes := HFlowContainer.new()
	botoes.add_theme_constant_override("h_separation", 6)
	botoes.add_theme_constant_override("v_separation", 6)
	_adicionar_botao(botoes, "−10°C", _terraformar.bind(id, {"temperatura": -10.0}))
	_adicionar_botao(botoes, "+10°C", _terraformar.bind(id, {"temperatura": 10.0}))
	_adicionar_botao(botoes, "−10% umidade", _terraformar.bind(id, {"umidade": -10.0}))
	_adicionar_botao(botoes, "+10% umidade", _terraformar.bind(id, {"umidade": 10.0}))
	_adicionar_botao(botoes, "Semear vida (%d fé)" % roundi(
		Cosmos.regra(dados_cosmos, "custo_semear", 12.0)
	), _semear.bind(id))
	var desfazer := _adicionar_botao(botoes, "Desfazer planeta", _destruir.bind(id))
	if str(planeta.get("origem", "")) == "inicial":
		desfazer.disabled = true
		desfazer.tooltip_text = str(dados_cosmos.get("textos", {}).get(
			"planeta_inicial", "O planeta inicial é protegido."
		))
	coluna.add_child(botoes)
	return painel


func _adicionar_botao(pai: Control, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _terraformar(planeta_id: String, ajustes: Dictionary) -> void:
	var resultado := Cosmos.terraformar(personagem, planeta_id, ajustes, dados_cosmos)
	_finalizar_acao(resultado)


func _semear(planeta_id: String) -> void:
	var resultado := Cosmos.semear_vida(personagem, planeta_id, dados_cosmos)
	_finalizar_acao(resultado)


func _destruir(planeta_id: String) -> void:
	var resultado := Cosmos.destruir_planeta(personagem, planeta_id, dados_cosmos)
	_finalizar_acao(resultado)


func _ao_criar_planeta() -> void:
	var resultado := Cosmos.criar_planeta(
		personagem, campo_nome.text, Time.get_unix_time_from_system(), dados_cosmos
	)
	campo_nome.text = ""
	_finalizar_acao(resultado)


func _finalizar_acao(resultado: Dictionary) -> void:
	var ok := bool(resultado.get("ok", false))
	rotulo_mensagem.text = str(resultado.get("texto", ""))
	rotulo_mensagem.add_theme_color_override(
		"font_color", Color("9fe6b0") if ok else Color("ff9a8a")
	)
	if ok:
		SaveSystem.salvar(personagem)
	_atualizar()


func _voltar() -> void:
	SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file(CENA_MAPA)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_ESCAPE:
		_voltar()
		get_viewport().set_input_as_handled()
