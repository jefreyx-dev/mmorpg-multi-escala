# Marco 37: painel do Codex.
#
# Mostra progresso, busca por texto e filtros por categoria/região/era. As
# entradas bloqueadas aparecem como "???" para não estragar a descoberta.
extends Control

const SaveSystem = preload("res://scripts/save_system.gd")
const Codex = preload("res://scripts/codex_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Localizacao = preload("res://scripts/localization_system.gd")
const Ascensao = preload("res://scripts/ascension_system.gd")

const CENA_REINO := "res://scenes/Main.tscn"
const COR_FUNDO := Color(0.045, 0.05, 0.055)
const COR_DOURADA := Color("d9b45a")

var personagem: Dictionary = {}
var dados: Dictionary = {}
var catalogo: Dictionary = {}
var filtro_categoria := "todos"
var filtro_regiao := ""
var filtro_era := ""
var busca := ""

var rotulo_progresso: Label
var campo_busca: LineEdit
var seletor_categoria: OptionButton
var seletor_regiao: OptionButton
var seletor_era: OptionButton
var lista_entradas: VBoxContainer
var rotulo_detalhe: Label


func _ready() -> void:
	dados = Codex.carregar_dados()
	catalogo = Inventario.carregar_catalogo()
	personagem = SaveSystem.carregar()
	_construir_fundo()
	_construir_interface()
	if personagem.is_empty():
		rotulo_progresso.text = "Nenhum personagem salvo."
		return
	Codex.normalizar_personagem(personagem, dados)
	Codex.sincronizar_inventario(personagem, catalogo, dados)
	# Marcos 22/58-69: a Ascensão e o planeta atual também viram entradas.
	if Ascensao.concluida(personagem):
		Codex.registrar_deus(personagem, "deus_" + str(personagem.get("raca_id", "")), dados)
	var planeta: Dictionary = personagem.get("planeta", {}) if personagem.get("planeta") is Dictionary else {}
	var planeta_id := str(planeta.get("id", ""))
	if not planeta_id.is_empty():
		Codex.registrar_planeta(personagem, planeta_id, dados)
		Codex.registrar_planeta(personagem, "planeta_inicial", dados)
	Localizacao.aplicar_global(personagem)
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
	margem.add_theme_constant_override("margin_top", 18)
	margem.add_theme_constant_override("margin_bottom", 18)
	add_child(margem)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	margem.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Codex, Bestiário e Enciclopédia"
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", COR_DOURADA)
	coluna.add_child(titulo)
	rotulo_progresso = Label.new()
	rotulo_progresso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(rotulo_progresso)

	# Filtros: texto, categoria, região e era.
	var linha_filtros := HFlowContainer.new()
	linha_filtros.add_theme_constant_override("h_separation", 6)
	linha_filtros.add_theme_constant_override("v_separation", 6)
	campo_busca = LineEdit.new()
	campo_busca.placeholder_text = "Buscar por nome, texto ou região"
	campo_busca.custom_minimum_size = Vector2(280.0, 0.0)
	campo_busca.text_changed.connect(_ao_buscar)
	linha_filtros.add_child(campo_busca)

	seletor_categoria = OptionButton.new()
	seletor_categoria.add_item("Todas as categorias", 0)
	for categoria in Codex.CATEGORIAS:
		seletor_categoria.add_item(str(Codex.ROTULOS.get(categoria, categoria)), seletor_categoria.item_count)
		seletor_categoria.set_item_metadata(seletor_categoria.item_count - 1, categoria)
	seletor_categoria.item_selected.connect(_ao_categoria)
	linha_filtros.add_child(seletor_categoria)

	seletor_regiao = OptionButton.new()
	seletor_regiao.add_item("Todas as regiões", 0)
	for regiao in Codex.regioes(dados):
		seletor_regiao.add_item(str(regiao), seletor_regiao.item_count)
	seletor_regiao.item_selected.connect(_ao_regiao)
	linha_filtros.add_child(seletor_regiao)

	seletor_era = OptionButton.new()
	seletor_era.add_item("Todas as eras", 0)
	for era in Codex.eras(dados):
		seletor_era.add_item(str(era), seletor_era.item_count)
	seletor_era.item_selected.connect(_ao_era)
	linha_filtros.add_child(seletor_era)
	coluna.add_child(linha_filtros)

	var divisor := HSeparator.new()
	coluna.add_child(divisor)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	lista_entradas = VBoxContainer.new()
	lista_entradas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_entradas.add_theme_constant_override("separation", 4)
	rolagem.add_child(lista_entradas)

	rotulo_detalhe = Label.new()
	rotulo_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_detalhe.text = "Selecione uma entrada desbloqueada para ler."
	coluna.add_child(rotulo_detalhe)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	var voltar := Button.new()
	voltar.text = "Voltar ao Reino"
	voltar.pressed.connect(_voltar)
	rodape.add_child(voltar)
	coluna.add_child(rodape)


func _atualizar() -> void:
	if personagem.is_empty():
		return
	rotulo_progresso.text = Codex.texto_painel(personagem, dados)
	for filho in lista_entradas.get_children():
		lista_entradas.remove_child(filho)
		filho.queue_free()
	var entradas := Codex.entradas(personagem, dados, filtro_categoria, busca, filtro_regiao, filtro_era)
	for entrada in entradas:
		var linha := Button.new()
		linha.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var nome := str(entrada.get("nome", ""))
		if not bool(entrada.get("desbloqueado", false)):
			nome = "??? — " + str(Codex.ROTULOS.get(str(entrada.get("categoria", "")), "Entrada"))
		linha.text = "%s  [%s | %s]" % [nome, str(entrada.get("regiao", "")), str(entrada.get("era", ""))]
		linha.disabled = not bool(entrada.get("desbloqueado", false))
		linha.pressed.connect(_ao_selecionar.bind(entrada))
		lista_entradas.add_child(linha)


func _ao_selecionar(entrada: Dictionary) -> void:
	rotulo_detalhe.text = "%s\n%s\nRegião: %s  |  Era: %s  |  Categoria: %s" % [
		str(entrada.get("nome", "")), str(entrada.get("texto", "")),
		str(entrada.get("regiao", "")), str(entrada.get("era", "")),
		str(Codex.ROTULOS.get(str(entrada.get("categoria", "")), entrada.get("categoria", ""))),
	]


func _ao_buscar(texto: String) -> void:
	busca = texto
	_atualizar()


func _ao_categoria(indice: int) -> void:
	filtro_categoria = str(seletor_categoria.get_item_metadata(indice)) if indice > 0 else "todos"
	_atualizar()


func _ao_regiao(indice: int) -> void:
	filtro_regiao = "" if indice <= 0 else str(seletor_regiao.get_item_text(indice))
	_atualizar()


func _ao_era(indice: int) -> void:
	filtro_era = "" if indice <= 0 else str(seletor_era.get_item_text(indice))
	_atualizar()


func _voltar() -> void:
	if not personagem.is_empty():
		SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file(CENA_REINO)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_ESCAPE:
		_voltar()
		get_viewport().set_input_as_handled()
