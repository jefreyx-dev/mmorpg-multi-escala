# Marcos 48–53: Conselho de Guerra da Fase 2.
# Camada visual da fundação RTS: recursos, construções, recrutamento, produção
# por ciclo e defesa contra ondas. A simulação fica em rts_system.gd.
extends Control

const Rts = preload("res://scripts/rts_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

const CENA_REINO := "res://scenes/Main.tscn"
const COR_FUNDO := Color(0.045, 0.05, 0.055)
const COR_PAINEL := Color(0.09, 0.10, 0.11, 0.97)
const COR_DOURADA := Color("d9b45a")

var personagem: Dictionary = {}
var dados_rts: Dictionary = {}
var rotulo_recursos: Label
var rotulo_resumo: Label
var rotulo_onda: Label
var rotulo_mensagem: Label
var lista_construcoes: HFlowContainer
var lista_unidades: HFlowContainer
var botao_defender: Button


func _ready() -> void:
	dados_rts = Rts.carregar_dados()
	personagem = SaveSystem.carregar()
	_construir_fundo()
	_construir_interface()
	if personagem.is_empty():
		rotulo_mensagem.text = str(dados_rts.get("textos", {}).get("sem_personagem", "Nenhum personagem salvo."))
		return
	Rts.normalizar_personagem(personagem, dados_rts)
	_atualizar()


func _construir_fundo() -> void:
	var fundo := ColorRect.new()
	fundo.color = COR_FUNDO
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)


func _construir_interface() -> void:
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 26)
	margem.add_theme_constant_override("margin_right", 26)
	margem.add_theme_constant_override("margin_top", 20)
	margem.add_theme_constant_override("margin_bottom", 20)
	add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = str(dados_rts.get("textos", {}).get("titulo", "Conselho de Guerra"))
	titulo.add_theme_font_size_override("font_size", 28)
	titulo.add_theme_color_override("font_color", COR_DOURADA)
	coluna.add_child(titulo)
	var subtitulo := Label.new()
	subtitulo.text = str(dados_rts.get("textos", {}).get(
		"subtitulo", "A província do Deus em tempo de estratégia."
	))
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(subtitulo)

	rotulo_recursos = Label.new()
	rotulo_recursos.add_theme_font_size_override("font_size", 17)
	rotulo_recursos.add_theme_color_override("font_color", Color("e3c15a"))
	coluna.add_child(rotulo_recursos)

	rotulo_resumo = Label.new()
	rotulo_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_resumo)

	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var conteudo := VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 8)
	rolagem.add_child(conteudo)

	var titulo_construcoes := Label.new()
	titulo_construcoes.text = "Construções"
	titulo_construcoes.add_theme_font_size_override("font_size", 18)
	conteudo.add_child(titulo_construcoes)
	lista_construcoes = HFlowContainer.new()
	lista_construcoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_construcoes.add_theme_constant_override("h_separation", 6)
	lista_construcoes.add_theme_constant_override("v_separation", 6)
	conteudo.add_child(lista_construcoes)

	var titulo_unidades := Label.new()
	titulo_unidades.text = "Exército"
	titulo_unidades.add_theme_font_size_override("font_size", 18)
	conteudo.add_child(titulo_unidades)
	lista_unidades = HFlowContainer.new()
	lista_unidades.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_unidades.add_theme_constant_override("h_separation", 6)
	lista_unidades.add_theme_constant_override("v_separation", 6)
	conteudo.add_child(lista_unidades)

	var separador := HSeparator.new()
	conteudo.add_child(separador)
	rotulo_onda = Label.new()
	rotulo_onda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_onda.add_theme_color_override("font_color", Color("ff9a8a"))
	conteudo.add_child(rotulo_onda)

	var linha_acoes := HBoxContainer.new()
	linha_acoes.add_theme_constant_override("separation", 8)
	var avancar := Button.new()
	avancar.text = "Avançar ciclo de produção"
	avancar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	avancar.pressed.connect(_ao_avancar)
	linha_acoes.add_child(avancar)
	botao_defender = Button.new()
	botao_defender.text = "Defender a província"
	botao_defender.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_defender.pressed.connect(_ao_defender)
	linha_acoes.add_child(botao_defender)
	conteudo.add_child(linha_acoes)

	rotulo_mensagem = Label.new()
	rotulo_mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_mensagem.add_theme_color_override("font_color", Color("ffe1a8"))
	coluna.add_child(rotulo_mensagem)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	var voltar := Button.new()
	voltar.text = str(dados_rts.get("textos", {}).get("voltar", "Voltar ao Reino"))
	voltar.pressed.connect(_voltar)
	rodape.add_child(voltar)
	coluna.add_child(rodape)


func _atualizar() -> void:
	if personagem.is_empty():
		return
	rotulo_recursos.text = Rts.resumo_recursos(personagem, dados_rts)
	rotulo_resumo.text = Rts.texto_painel(personagem, dados_rts)
	rotulo_onda.text = Rts.resumo_onda(personagem, dados_rts)
	botao_defender.disabled = Rts.onda_atual(personagem, dados_rts).is_empty()

	for filho in lista_construcoes.get_children():
		lista_construcoes.remove_child(filho)
		filho.queue_free()
	for modelo in dados_rts.get("construcoes", []):
		if modelo is Dictionary:
			_adicionar_botao_construcao(modelo)
	for filho in lista_unidades.get_children():
		lista_unidades.remove_child(filho)
		filho.queue_free()
	for modelo in dados_rts.get("unidades", []):
		if modelo is Dictionary:
			_adicionar_botao_unidade(modelo)


func _adicionar_botao_construcao(modelo: Dictionary) -> void:
	var tipo_id := str(modelo.get("id", ""))
	var botao := Button.new()
	botao.text = "Construir %s (%s)" % [
		str(modelo.get("nome", tipo_id)), Rts.custo_texto(modelo)
	]
	botao.tooltip_text = str(modelo.get("descricao", ""))
	botao.pressed.connect(_ao_construir.bind(tipo_id))
	lista_construcoes.add_child(botao)


func _adicionar_botao_unidade(modelo: Dictionary) -> void:
	var tipo_id := str(modelo.get("id", ""))
	var botao := Button.new()
	botao.text = "Recrutar %s (%s)" % [
		str(modelo.get("nome", tipo_id)), Rts.custo_texto(modelo)
	]
	botao.tooltip_text = str(modelo.get("descricao", ""))
	botao.pressed.connect(_ao_recrutar.bind(tipo_id))
	lista_unidades.add_child(botao)


func _ao_construir(tipo_id: String) -> void:
	var resultado := Rts.construir(personagem, tipo_id, dados_rts)
	_finalizar(resultado)


func _ao_recrutar(tipo_id: String) -> void:
	var resultado := Rts.recrutar(personagem, tipo_id, dados_rts)
	_finalizar(resultado)


func _ao_avancar() -> void:
	var resultado := Rts.produzir(personagem, 1, dados_rts)
	var ganho: Dictionary = resultado.get("ganho", {})
	if ganho.is_empty():
		rotulo_mensagem.text = "Nenhuma construção produz recursos ainda."
		rotulo_mensagem.add_theme_color_override("font_color", Color("ffd8a8"))
		return
	var partes: PackedStringArray = []
	for recurso in ganho:
		partes.append("%s +%d" % [str(recurso).capitalize(), roundi(float(ganho[recurso]))])
	_finalizar({"ok": true, "texto": "Ciclo concluído: " + ", ".join(partes)})


func _ao_defender() -> void:
	var resultado := Rts.defender(personagem, dados_rts)
	_finalizar(resultado)


func _finalizar(resultado: Dictionary) -> void:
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
	get_tree().change_scene_to_file(CENA_REINO)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_ESCAPE:
		_voltar()
		get_viewport().set_input_as_handled()
