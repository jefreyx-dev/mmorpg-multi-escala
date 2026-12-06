# Marcos 48–57: Conselho de Guerra da Fase 2.
# Camada visual da fundação RTS e da profundidade: recursos, construções,
# recrutamento, produção, ondas, muralhas, cerco, formações, avatar divino,
# diplomacia e minimapa. A simulação fica em rts_system.gd e
# rts_strategy_system.gd.
extends Control

const Rts = preload("res://scripts/rts_system.gd")
const Estrategia = preload("res://scripts/rts_strategy_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

const CENA_REINO := "res://scenes/Main.tscn"
const COR_FUNDO := Color(0.045, 0.05, 0.055)
const COR_PAINEL := Color(0.09, 0.10, 0.11, 0.97)
const COR_DOURADA := Color("d9b45a")

var personagem: Dictionary = {}
var dados_rts: Dictionary = {}
var dados_diplomacia: Dictionary = {}
var rotulo_recursos: Label
var rotulo_resumo: Label
var rotulo_onda: Label
var rotulo_mensagem: Label
var rotulo_fortaleza: Label
var rotulo_avatar: Label
var rotulo_diplomacia: Label
var rotulo_alertas: Label
var lista_construcoes: HFlowContainer
var lista_unidades: HFlowContainer
var botao_defender: Button
var botao_portao: Button
var seletor_deus: OptionButton
var deuses_ids: Array = []
var minimapa_grade: GridContainer


func _ready() -> void:
	dados_rts = Rts.carregar_dados()
	dados_diplomacia = Estrategia.carregar_diplomacia()
	personagem = SaveSystem.carregar()
	_construir_fundo()
	_construir_interface()
	if personagem.is_empty():
		rotulo_mensagem.text = str(dados_rts.get("textos", {}).get("sem_personagem", "Nenhum personagem salvo."))
		return
	Estrategia.normalizar_personagem(personagem, dados_rts)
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

	# Marco 54: muralhas, torres, portão e cerco.
	var titulo_fortaleza := Label.new()
	titulo_fortaleza.text = "Fortaleza e cerco"
	titulo_fortaleza.add_theme_font_size_override("font_size", 18)
	titulo_fortaleza.add_theme_color_override("font_color", Color("c8b98a"))
	conteudo.add_child(titulo_fortaleza)
	rotulo_fortaleza = Label.new()
	rotulo_fortaleza.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_fortaleza)
	var botoes_fortaleza := HFlowContainer.new()
	botoes_fortaleza.add_theme_constant_override("h_separation", 6)
	botoes_fortaleza.add_theme_constant_override("v_separation", 6)
	_adicionar_botao(botoes_fortaleza, "Erguer muralha", _ao_muralha)
	_adicionar_botao(botoes_fortaleza, "Erguer torre", _ao_torre)
	_adicionar_botao(botoes_fortaleza, "Construir portão", _ao_portao)
	botao_portao = _adicionar_botao(botoes_fortaleza, "Abrir/fechar portão", _ao_alternar_portao)
	_adicionar_botao(botoes_fortaleza, "Iniciar cerco (aríete)", _ao_iniciar_cerco)
	_adicionar_botao(botoes_fortaleza, "Avançar cerco", _ao_avancar_cerco)
	_adicionar_botao(botoes_fortaleza, "Reparar portão", _ao_reparar_portao)
	conteudo.add_child(botoes_fortaleza)

	# Marco 56: formações, ordens e avatar divino.
	var titulo_formacao := Label.new()
	titulo_formacao.text = "Formações e ordens"
	titulo_formacao.add_theme_font_size_override("font_size", 18)
	titulo_formacao.add_theme_color_override("font_color", Color("9fd6c8"))
	conteudo.add_child(titulo_formacao)
	var botoes_formacao := HFlowContainer.new()
	botoes_formacao.add_theme_constant_override("h_separation", 6)
	botoes_formacao.add_theme_constant_override("v_separation", 6)
	for formacao_id in dados_rts.get("formacoes", {}):
		var modelo: Dictionary = dados_rts["formacoes"][formacao_id]
		_adicionar_botao(botoes_formacao, "Formação %s" % str(modelo.get("nome", formacao_id)),
			_ao_formacao.bind(str(formacao_id)))
	_adicionar_botao(botoes_formacao, "Avançar", _ao_ordem.bind("avancar"))
	_adicionar_botao(botoes_formacao, "Segurar", _ao_ordem.bind("segurar"))
	_adicionar_botao(botoes_formacao, "Atacar", _ao_ordem.bind("atacar"))
	_adicionar_botao(botoes_formacao, "Recuar", _ao_ordem.bind("recuar"))
	conteudo.add_child(botoes_formacao)

	rotulo_avatar = Label.new()
	rotulo_avatar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_avatar)
	var botoes_avatar := HFlowContainer.new()
	botoes_avatar.add_theme_constant_override("h_separation", 6)
	botoes_avatar.add_theme_constant_override("v_separation", 6)
	_adicionar_botao(botoes_avatar, "Descer avatar divino", _ao_descer_avatar)
	_adicionar_botao(botoes_avatar, "Tempestade", _ao_poder_climatico.bind("tempestade"))
	_adicionar_botao(botoes_avatar, "Terremoto", _ao_poder_climatico.bind("terremoto"))
	_adicionar_botao(botoes_avatar, "Névoa", _ao_poder_climatico.bind("nevoa"))
	_adicionar_botao(botoes_avatar, "Retornar avatar", _ao_retornar_avatar)
	conteudo.add_child(botoes_avatar)

	# Marco 55: diplomacia entre deuses.
	var titulo_diplomacia := Label.new()
	titulo_diplomacia.text = "Diplomacia entre deuses"
	titulo_diplomacia.add_theme_font_size_override("font_size", 18)
	titulo_diplomacia.add_theme_color_override("font_color", Color("c9a6ff"))
	conteudo.add_child(titulo_diplomacia)
	var linha_deus := HBoxContainer.new()
	linha_deus.add_theme_constant_override("separation", 6)
	seletor_deus = OptionButton.new()
	seletor_deus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deuses_ids.clear()
	for deus in Estrategia.deuses_lista():
		if not deus is Dictionary:
			continue
		var deus_id := str(deus.get("id", ""))
		deuses_ids.append(deus_id)
		seletor_deus.add_item(str(deus.get("nome", deus_id)))
	linha_deus.add_child(seletor_deus)
	conteudo.add_child(linha_deus)
	rotulo_diplomacia = Label.new()
	rotulo_diplomacia.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_diplomacia)
	var botoes_diplomacia := HFlowContainer.new()
	botoes_diplomacia.add_theme_constant_override("h_separation", 6)
	botoes_diplomacia.add_theme_constant_override("v_separation", 6)
	_adicionar_botao(botoes_diplomacia, "Aliança", _ao_diplomacia.bind("alianca"))
	_adicionar_botao(botoes_diplomacia, "Tributo", _ao_diplomacia.bind("tributo"))
	_adicionar_botao(botoes_diplomacia, "Ameaça", _ao_diplomacia.bind("ameaca"))
	_adicionar_botao(botoes_diplomacia, "Trégua", _ao_diplomacia.bind("tregua"))
	_adicionar_botao(botoes_diplomacia, "Guerra santa", _ao_diplomacia.bind("guerra_santa"))
	conteudo.add_child(botoes_diplomacia)

	# Marco 57: minimapa e alertas.
	var titulo_minimapa := Label.new()
	titulo_minimapa.text = "Minimapa da província"
	titulo_minimapa.add_theme_font_size_override("font_size", 18)
	conteudo.add_child(titulo_minimapa)
	minimapa_grade = GridContainer.new()
	minimapa_grade.columns = 8
	minimapa_grade.add_theme_constant_override("h_separation", 2)
	minimapa_grade.add_theme_constant_override("v_separation", 2)
	conteudo.add_child(minimapa_grade)
	rotulo_alertas = Label.new()
	rotulo_alertas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_alertas.add_theme_color_override("font_color", Color("ffe1a8"))
	conteudo.add_child(rotulo_alertas)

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


func _adicionar_botao(pai: Control, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _atualizar() -> void:
	if personagem.is_empty():
		return
	rotulo_recursos.text = Rts.resumo_recursos(personagem, dados_rts) \
		+ "  |  Ouro do herói: %d" % Mercado.ouro(personagem)
	rotulo_resumo.text = Rts.texto_painel(personagem, dados_rts)
	rotulo_onda.text = Rts.resumo_onda(personagem, dados_rts)
	botao_defender.disabled = Rts.onda_atual(personagem, dados_rts).is_empty()

	var portao := Estrategia.portao(personagem)
	var cerco := Estrategia.cerco(personagem)
	rotulo_fortaleza.text = (
		"Muralhas %d/%d  |  Torres %d/%d  |  Portão %d/%d (%s)\n"
		+ "Cerco: %s  |  Formação: %s  |  Ordem: %s"
	) % [
		Estrategia.muralhas(personagem), roundi(Rts.regra(dados_rts, "muralhas_max", 4.0)),
		Estrategia.torres(personagem), roundi(Rts.regra(dados_rts, "torres_max", 6.0)),
		roundi(float(portao.get("vida", 0.0))), roundi(float(portao.get("max", 0.0))),
		"aberto" if bool(portao.get("aberto", true)) else "fechado",
		("ativo, %d turno(s), %d suprimentos" % [
			int(cerco.get("tempo", 0)), roundi(float(cerco.get("suprimentos", 0.0)))
		]) if bool(cerco.get("ativo", false)) else "inativo",
		str(Rts.estado(personagem).get("formacao", "linha")),
		str(Rts.estado(personagem).get("ordem", "segurar")),
	]
	botao_portao.disabled = float(portao.get("max", 0.0)) <= 0.0
	var avatar: Dictionary = Rts.estado(personagem).get("avatar", {})
	rotulo_avatar.text = "Avatar: %s  |  Turnos: %d  |  Recarga: %d  |  Dano acumulado: %d" % [
		"no campo" if bool(avatar.get("ativo", false)) else "no trono",
		int(avatar.get("turnos", 0)), int(avatar.get("cooldown", 0)),
		roundi(float(avatar.get("dano", 0.0))),
	]
	rotulo_diplomacia.text = Estrategia.status_diplomatico(personagem)
	rotulo_alertas.text = "\n".join(Rts.estado(personagem).get("alertas", []))
	_atualizar_minimapa()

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


func _atualizar_minimapa() -> void:
	if minimapa_grade == null:
		return
	for filho in minimapa_grade.get_children():
		minimapa_grade.remove_child(filho)
		filho.queue_free()
	var grade := Estrategia.minimapa(personagem)
	for linha in grade:
		for simbolo in linha:
			var celula := Label.new()
			celula.text = str(simbolo)
			celula.custom_minimum_size = Vector2(22.0, 22.0)
			celula.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			celula.add_theme_color_override("font_color", _cor_minimapa(str(simbolo)))
			minimapa_grade.add_child(celula)


func _cor_minimapa(simbolo: String) -> Color:
	match simbolo:
		"C":
			return Color("e7c56b")
		"▓":
			return Color("9aa0a6")
		"T":
			return Color("8ecae6")
		"P", "p":
			return Color("c9a44a")
		"u":
			return Color("9fe6b0")
		"E":
			return Color("ff8a7a")
	return Color("5a6472")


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
	_finalizar(Rts.construir(personagem, tipo_id, dados_rts))


func _ao_recrutar(tipo_id: String) -> void:
	_finalizar(Rts.recrutar(personagem, tipo_id, dados_rts))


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
	var poder := Estrategia.poder_defensivo(personagem, dados_rts)
	var resultado := Rts.defender(personagem, dados_rts)
	if bool(resultado.get("ok", false)):
		resultado["texto"] = str(resultado.get("texto", "")) + " Poder defensivo: %d." % roundi(poder)
	_finalizar(resultado)


func _ao_muralha() -> void:
	_finalizar(Estrategia.construir_muralha(personagem, dados_rts))


func _ao_torre() -> void:
	_finalizar(Estrategia.construir_torre(personagem, dados_rts))


func _ao_portao() -> void:
	_finalizar(Estrategia.construir_portao(personagem, dados_rts))


func _ao_alternar_portao() -> void:
	var portao := Estrategia.portao(personagem)
	_finalizar(Estrategia.abrir_portao(personagem, not bool(portao.get("aberto", true))))


func _ao_reparar_portao() -> void:
	_finalizar(Estrategia.reparar_portao(personagem, dados_rts))


func _ao_iniciar_cerco() -> void:
	_finalizar(Estrategia.iniciar_cerco(personagem, dados_rts))


func _ao_avancar_cerco() -> void:
	_finalizar(Estrategia.avancar_cerco(personagem, dados_rts))


func _ao_formacao(formacao_id: String) -> void:
	_finalizar(Estrategia.aplicar_formacao(personagem, formacao_id, dados_rts))


func _ao_ordem(ordem: String) -> void:
	_finalizar(Estrategia.comandar(personagem, ordem))


func _ao_descer_avatar() -> void:
	_finalizar(Estrategia.descer_avatar(personagem, dados_rts))


func _ao_poder_climatico(poder_id: String) -> void:
	_finalizar(Estrategia.poder_climatico(personagem, poder_id, dados_rts))


func _ao_retornar_avatar() -> void:
	_finalizar(Estrategia.retornar_avatar(personagem))


func _ao_diplomacia(acao: String) -> void:
	if deuses_ids.is_empty() or seletor_deus == null:
		return
	var indice := maxi(0, seletor_deus.selected)
	var deus_id := str(deuses_ids[indice]) if indice < deuses_ids.size() else str(deuses_ids[0])
	_finalizar(Estrategia.agir(personagem, deus_id, acao, dados_diplomacia))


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
