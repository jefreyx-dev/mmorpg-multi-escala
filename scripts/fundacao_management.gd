# Marcos 70-79: painel das Crônicas do Mundo.
# Reúne mundo vivo, eventos dinâmicos, leilão, guildas, áudio, performance,
# tutorial, acessibilidade e o adaptador online local em uma única tela.
extends Control

const SaveSystem = preload("res://scripts/save_system.gd")
const Audio = preload("res://scripts/audio_system.gd")
const Mundo = preload("res://scripts/world_clock_system.gd")
const Vivo = preload("res://scripts/living_world_system.gd")
const Eventos = preload("res://scripts/dynamic_event_system.gd")
const Leilao = preload("res://scripts/auction_system.gd")
const Guildas = preload("res://scripts/guild_system.gd")
const Desempenho = preload("res://scripts/performance_system.gd")
const Localizacao = preload("res://scripts/localization_system.gd")
const Gateway = preload("res://scripts/multiplayer_gateway.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Rts = preload("res://scripts/rts_system.gd")

const CENA_REINO := "res://scenes/Main.tscn"
const COR_FUNDO := Color(0.045, 0.05, 0.055)
const COR_DOURADA := Color("d9b45a")

var personagem: Dictionary = {}
var dados_audio: Dictionary = {}
var dados_mundo: Dictionary = {}
var dados_vivo: Dictionary = {}
var dados_eventos: Dictionary = {}
var dados_leilao: Dictionary = {}
var dados_guildas: Dictionary = {}
var dados_performance: Dictionary = {}
var dados_localizacao: Dictionary = {}

var rotulo_recursos: Label
var rotulo_mundo: Label
var rotulo_mundo_vivo: Label
var rotulo_eventos: Label
var rotulo_leilao: Label
var rotulo_guilda: Label
var rotulo_performance: Label
var rotulo_tutorial: Label
var rotulo_mensagem: Label
var lista_eventos: VBoxContainer
var campo_guilda: LineEdit


func _ready() -> void:
	dados_audio = Audio.carregar_dados()
	dados_mundo = Mundo.carregar_dados()
	dados_vivo = Vivo.carregar_dados()
	dados_eventos = Eventos.carregar_dados()
	dados_leilao = Leilao.carregar_dados()
	dados_guildas = Guildas.carregar_dados()
	dados_performance = Desempenho.carregar_dados()
	dados_localizacao = Localizacao.carregar_dados()
	personagem = SaveSystem.carregar()
	_construir_fundo()
	_construir_interface()
	if personagem.is_empty():
		rotulo_mensagem.text = "Nenhum personagem salvo."
		return
	_normalizar()
	_atualizar()


func _normalizar() -> void:
	Audio.normalizar_personagem(personagem, dados_audio)
	Mundo.normalizar_personagem(personagem, dados_mundo)
	Vivo.normalizar_personagem(personagem, dados_vivo)
	Eventos.normalizar_personagem(personagem, dados_eventos)
	Leilao.normalizar_personagem(personagem, dados_leilao)
	Guildas.normalizar_personagem(personagem, dados_guildas)
	Desempenho.normalizar_personagem(personagem, dados_performance)
	Localizacao.normalizar_personagem(personagem, dados_localizacao)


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
	titulo.text = "Crônicas do Mundo — Fundação e Escala"
	titulo.add_theme_font_size_override("font_size", 26)
	titulo.add_theme_color_override("font_color", COR_DOURADA)
	coluna.add_child(titulo)
	var subtitulo := Label.new()
	subtitulo.text = "Save versionado, áudio, mundo vivo, eventos, leilão, guildas, performance e acessibilidade."
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(subtitulo)

	rotulo_recursos = Label.new()
	rotulo_recursos.add_theme_font_size_override("font_size", 16)
	rotulo_recursos.add_theme_color_override("font_color", Color("e3c15a"))
	coluna.add_child(rotulo_recursos)

	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var conteudo := VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 8)
	rolagem.add_child(conteudo)

	# Mundo e clima (Marco 72).
	conteudo.add_child(_titulo_secao("Mundo, clima e horário", Color("9fd6c8")))
	rotulo_mundo = Label.new()
	rotulo_mundo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_mundo)
	var linha_mundo := HFlowContainer.new()
	linha_mundo.add_theme_constant_override("h_separation", 6)
	_adicionar_botao(linha_mundo, "Avançar 1 hora", _ao_avancar_hora)
	_adicionar_botao(linha_mundo, "Avançar 6 horas", _ao_avancar_seis)
	_adicionar_botao(linha_mundo, "Forçar chuva", _ao_forcar_chuva)
	_adicionar_botao(linha_mundo, "Gerar evento", _ao_gerar_evento)
	conteudo.add_child(linha_mundo)

	# NPCs e economia viva (Marco 73).
	conteudo.add_child(_titulo_secao("Cidade viva e comércio", Color("c8b98a")))
	rotulo_mundo_vivo = Label.new()
	rotulo_mundo_vivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_mundo_vivo)
	var linha_vivo := HFlowContainer.new()
	linha_vivo.add_theme_constant_override("h_separation", 6)
	_adicionar_botao(linha_vivo, "Comprar poção (2)", _ao_comprar_pocao)
	_adicionar_botao(linha_vivo, "Comprar madeira (5)", _ao_comprar_madeira)
	_adicionar_botao(linha_vivo, "Fofoca da cidade", _ao_fofoca)
	conteudo.add_child(linha_vivo)

	# Eventos dinâmicos (Marco 74).
	conteudo.add_child(_titulo_secao("Eventos dinâmicos", Color("ffcf8a")))
	rotulo_eventos = Label.new()
	rotulo_eventos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_eventos)
	lista_eventos = VBoxContainer.new()
	lista_eventos.add_theme_constant_override("separation", 4)
	conteudo.add_child(lista_eventos)

	# Leilão e caravanas (Marco 75).
	conteudo.add_child(_titulo_secao("Leilão e caravanas", Color("c9a6ff")))
	rotulo_leilao = Label.new()
	rotulo_leilao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_leilao)
	var linha_leilao := HFlowContainer.new()
	linha_leilao.add_theme_constant_override("h_separation", 6)
	_adicionar_botao(linha_leilao, "Vender madeira x2 (10)", _ao_vender_madeira)
	_adicionar_botao(linha_leilao, "Comprar poção x1 (30)", _ao_ordem_compra)
	_adicionar_botao(linha_leilao, "Executar 1ª ordem", _ao_executar_ordem)
	_adicionar_botao(linha_leilao, "Caravana de madeira", _ao_caravana)
	conteudo.add_child(linha_leilao)

	# Guildas (Marco 76).
	conteudo.add_child(_titulo_secao("Guilda e reputação", Color("a6ffc9")))
	rotulo_guilda = Label.new()
	rotulo_guilda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_guilda)
	var linha_guilda := HBoxContainer.new()
	linha_guilda.add_theme_constant_override("separation", 6)
	campo_guilda = LineEdit.new()
	campo_guilda.text = "Irmandade da Aurora"
	campo_guilda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_guilda.add_child(campo_guilda)
	_adicionar_botao(linha_guilda, "Fundar", _ao_fundar_guilda)
	_adicionar_botao(linha_guilda, "Depositar 100", _ao_depositar_guilda)
	_adicionar_botao(linha_guilda, "Meta: cofre", _ao_meta_guilda)
	_adicionar_botao(linha_guilda, "Contribuir 500", _ao_contribuir_meta)
	conteudo.add_child(linha_guilda)

	# Áudio (Marco 71).
	conteudo.add_child(_titulo_secao("Áudio adaptativo", Color("8fd3ff")))
	var linha_audio := HFlowContainer.new()
	linha_audio.add_theme_constant_override("h_separation", 6)
	_adicionar_botao(linha_audio, "Música -3 dB", _ao_musica_menos)
	_adicionar_botao(linha_audio, "Música +3 dB", _ao_musica_mais)
	_adicionar_botao(linha_audio, "Silenciar/reativar", _ao_mudo)
	_adicionar_botao(linha_audio, "SFX coleta", _ao_sfx)
	conteudo.add_child(linha_audio)

	# Performance (Marco 78).
	conteudo.add_child(_titulo_secao("Performance e LOD", Color("ffb1a6")))
	rotulo_performance = Label.new()
	rotulo_performance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_performance)
	var linha_perf := HFlowContainer.new()
	linha_perf.add_theme_constant_override("h_separation", 6)
	_adicionar_botao(linha_perf, "Rodar estresse", _ao_estresse)
	_adicionar_botao(linha_perf, "Testar sessão online local", _ao_sessao_local)
	conteudo.add_child(linha_perf)

	# Localização, tutorial e acessibilidade (Marco 79).
	conteudo.add_child(_titulo_secao("Idioma, tutorial e acessibilidade", Color("c9d6ff")))
	var linha_idiomas := HFlowContainer.new()
	linha_idiomas.add_theme_constant_override("h_separation", 6)
	_adicionar_botao(linha_idiomas, "Português", _ao_idioma.bind("pt"))
	_adicionar_botao(linha_idiomas, "English", _ao_idioma.bind("en"))
	_adicionar_botao(linha_idiomas, "Español", _ao_idioma.bind("es"))
	_adicionar_botao(linha_idiomas, "Escala -", _ao_escala.bind(-0.25))
	_adicionar_botao(linha_idiomas, "Escala +", _ao_escala.bind(0.25))
	_adicionar_botao(linha_idiomas, "Alto contraste", _ao_contraste)
	_adicionar_botao(linha_idiomas, "Modo daltônico", _ao_daltonico)
	conteudo.add_child(linha_idiomas)
	rotulo_tutorial = Label.new()
	rotulo_tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	conteudo.add_child(rotulo_tutorial)
	_adicionar_botao(conteudo, "Concluir passo do tutorial", _ao_concluir_tutorial)

	rotulo_mensagem = Label.new()
	rotulo_mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_mensagem.add_theme_color_override("font_color", Color("ffe1a8"))
	coluna.add_child(rotulo_mensagem)

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_END
	var voltar := Button.new()
	voltar.text = "Voltar ao Reino"
	voltar.pressed.connect(_voltar)
	rodape.add_child(voltar)
	coluna.add_child(rodape)


func _titulo_secao(texto: String, cor: Color) -> Label:
	var titulo := Label.new()
	titulo.text = texto
	titulo.add_theme_font_size_override("font_size", 18)
	titulo.add_theme_color_override("font_color", cor)
	return titulo


func _adicionar_botao(pai: Control, texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _atualizar() -> void:
	if personagem.is_empty():
		return
	rotulo_recursos.text = "Ouro: %d | Glória: %d | Fé: %d | Dia %d" % [
		Mercado.ouro(personagem), int(personagem.get("gloria", 0)),
		roundi(float((personagem.get("cosmos", {}) as Dictionary).get("fe", 0.0))),
		int((personagem.get("mundo", {}) as Dictionary).get("dia", 1)),
	]
	rotulo_mundo.text = Mundo.hud(personagem, dados_mundo) + "\nPrevisão: " + Mundo.previsao_texto(personagem, dados_mundo)
	rotulo_mundo_vivo.text = Vivo.texto_painel(personagem, _hora(), dados_vivo)
	rotulo_eventos.text = Eventos.texto_painel(personagem, dados_eventos)
	rotulo_leilao.text = Leilao.texto_painel(personagem, dados_leilao)
	rotulo_guilda.text = Guildas.texto_painel(personagem, dados_guildas)
	rotulo_performance.text = Desempenho.texto_hud(personagem, dados_performance)
	rotulo_tutorial.text = Localizacao.texto_config(personagem, dados_localizacao) + "\n" + _texto_tutorial()
	_reconstruir_eventos()


func _hora() -> float:
	return float((personagem.get("mundo", {}) as Dictionary).get("tempo", 8.0))


func _texto_tutorial() -> String:
	var passo := Localizacao.tutorial_passo(personagem, "mundo", dados_localizacao)
	if passo.is_empty():
		return "Tutorial do mundo concluído."
	return "Tutorial: %s — %s" % [str(passo.get("titulo", "")), str(passo.get("texto", ""))]


func _reconstruir_eventos() -> void:
	for filho in lista_eventos.get_children():
		lista_eventos.remove_child(filho)
		filho.queue_free()
	var eventos: Dictionary = personagem.get("eventos_dinamicos", {})
	var ativos: Array = eventos.get("ativos", []) if eventos.get("ativos") is Array else []
	for evento in ativos:
		if not evento is Dictionary:
			continue
		var caixa := VBoxContainer.new()
		var titulo := Label.new()
		titulo.text = "%s — %s" % [str(evento.get("nome", "")), str(evento.get("texto", ""))]
		titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caixa.add_child(titulo)
		var linha := HFlowContainer.new()
		linha.add_theme_constant_override("h_separation", 6)
		var modelo := _modelo_evento(str(evento.get("modelo", "")))
		for escolha in modelo.get("escolhas", []):
			if escolha is Dictionary:
				_adicionar_botao(linha, str(escolha.get("texto", "")),
					_ao_escolher_evento.bind(str(evento.get("id", "")), str(escolha.get("id", ""))))
		caixa.add_child(linha)
		lista_eventos.add_child(caixa)


func _modelo_evento(modelo_id: String) -> Dictionary:
	for entrada in dados_eventos.get("eventos", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == modelo_id:
			return entrada
	return {}


func _finalizar(resultado: Dictionary) -> void:
	var ok := bool(resultado.get("ok", false))
	rotulo_mensagem.text = str(resultado.get("texto", ""))
	rotulo_mensagem.add_theme_color_override("font_color", Color("9fe6b0") if ok else Color("ff9a8a"))
	if ok:
		SaveSystem.salvar(personagem)
	_atualizar()


func _ao_avancar_hora() -> void:
	_finalizar(Mundo.avancar(personagem, 3600.0, _bioma(), dados_mundo))
	Vivo.atualizar(personagem, _hora(), Time.get_unix_time_from_system(), dados_vivo)


func _ao_avancar_seis() -> void:
	_finalizar(Mundo.avancar(personagem, 21600.0, _bioma(), dados_mundo))
	Vivo.atualizar(personagem, _hora(), Time.get_unix_time_from_system(), dados_vivo)


func _ao_forcar_chuva() -> void:
	_finalizar(Mundo.definir_clima(personagem, "chuva", dados_mundo))


func _ao_gerar_evento() -> void:
	var contexto := {"comida": float(Rts.recursos_atuais(personagem).get("comida", 0.0))}
	_finalizar(Eventos.gerar(personagem, contexto, Time.get_unix_time_from_system(), dados_eventos))


func _ao_escolher_evento(evento_id: String, escolha_id: String) -> void:
	_finalizar(Eventos.escolher(personagem, evento_id, escolha_id, dados_eventos))


func _ao_comprar_pocao() -> void:
	_finalizar(Vivo.comprar(personagem, "mercado_vale", "pocao_menor", 2, dados_vivo))


func _ao_comprar_madeira() -> void:
	_finalizar(Vivo.comprar(personagem, "mercado_vale", "madeira_bruta", 5, dados_vivo))


func _ao_fofoca() -> void:
	_finalizar({"ok": true, "texto": Vivo.fofoca(personagem, dados_vivo)})


func _ao_vender_madeira() -> void:
	_finalizar(Leilao.criar_ordem(personagem, "venda", "madeira_bruta", 2, 10, dados_leilao))


func _ao_ordem_compra() -> void:
	_finalizar(Leilao.criar_ordem(personagem, "compra", "pocao_menor", 1, 30, dados_leilao))


func _ao_executar_ordem() -> void:
	var ordens: Array = personagem.get("leilao", {}).get("ordens", [])
	if ordens.is_empty():
		_finalizar({"ok": false, "texto": "Não há ordens abertas."})
		return
	_finalizar(Leilao.executar_ordem(personagem, str((ordens[0] as Dictionary).get("id", "")), dados_leilao))


func _ao_caravana() -> void:
	_finalizar(Leilao.enviar_caravana(personagem, "cidade_vale", "refugio", "madeira_bruta", 2,
		Time.get_unix_time_from_system(), dados_leilao))


func _ao_fundar_guilda() -> void:
	_finalizar(Guildas.criar_guilda(personagem, campo_guilda.text, dados_guildas))


func _ao_depositar_guilda() -> void:
	_finalizar(Guildas.depositar_cofre(personagem, 100, dados_guildas))


func _ao_meta_guilda() -> void:
	_finalizar(Guildas.iniciar_meta(personagem, "cofre_de_guerra", dados_guildas))


func _ao_contribuir_meta() -> void:
	_finalizar(Guildas.contribuir_meta(personagem, 500, dados_guildas))


func _ao_musica_menos() -> void:
	_finalizar(Audio.ajustar_canal(personagem, "Musica", -3.0, dados_audio))


func _ao_musica_mais() -> void:
	_finalizar(Audio.ajustar_canal(personagem, "Musica", 3.0, dados_audio))


func _ao_mudo() -> void:
	_finalizar(Audio.alternar_mudo(personagem, dados_audio))


func _ao_sfx() -> void:
	_finalizar(Audio.registrar_sfx(personagem, "coleta", dados_audio))


func _ao_estresse() -> void:
	_finalizar(Desempenho.teste_estresse(personagem, dados_performance))


func _ao_sessao_local() -> void:
	var servidor := Gateway.criar_servidor()
	var conta_a := Gateway.criar_conta(servidor, "jogador_a", "segredo_a")
	var conta_b := Gateway.criar_conta(servidor, "jogador_b", "segredo_b")
	var sessao := Gateway.criar_sessao(servidor, personagem, 2)
	var sessao_id := str(sessao.get("sessao", ""))
	var a := Gateway.entrar(servidor, sessao_id, conta_a.get("conta", {}))
	var b := Gateway.entrar(servidor, sessao_id, conta_b.get("conta", {}))
	var id_a := str((conta_a.get("conta", {}) as Dictionary).get("id", ""))
	var id_b := str((conta_b.get("conta", {}) as Dictionary).get("id", ""))
	Gateway.aplicar_acao(servidor, sessao_id, id_a, {"tipo": "mover", "x": 3.0, "y": 1.0, "z": 2.0})
	var sync := Gateway.sincronizar(servidor, sessao_id, id_b)
	var ok := bool(a.get("ok", false)) and bool(b.get("ok", false)) and bool(sync.get("ok", false))
	_finalizar({
		"ok": ok,
		"texto": "Sessão local: dois clientes sincronizados na versão %d. %s" % [
			int(sync.get("versao", 0)), Gateway.modo_offline().get("texto", ""),
		],
	})


func _ao_idioma(idioma: String) -> void:
	_finalizar(Localizacao.definir_idioma(personagem, idioma))


func _ao_escala(delta: float) -> void:
	_finalizar(Localizacao.definir_acessibilidade(
		personagem, "escala_ui", Localizacao.escala_ui(personagem) + delta, dados_localizacao
	))
	Localizacao.aplicar_global(personagem, dados_localizacao)


func _ao_contraste() -> void:
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	_finalizar(Localizacao.definir_acessibilidade(
		personagem, "alto_contraste", not bool(acess.get("alto_contraste", false)), dados_localizacao
	))


func _ao_daltonico() -> void:
	var acess: Dictionary = personagem["configuracoes"]["acessibilidade"]
	_finalizar(Localizacao.definir_acessibilidade(
		personagem, "modo_daltonico", not bool(acess.get("modo_daltonico", false)), dados_localizacao
	))


func _ao_concluir_tutorial() -> void:
	var passo := Localizacao.tutorial_passo(personagem, "mundo", dados_localizacao)
	if passo.is_empty():
		_finalizar({"ok": true, "texto": "Tutorial já concluído."})
		return
	_finalizar(Localizacao.concluir_passo(personagem, str(passo.get("id", ""))))


func _bioma() -> String:
	var planeta: Dictionary = personagem.get("planeta", {}) if personagem.get("planeta") is Dictionary else {}
	return str(planeta.get("bioma", "planicie"))


func _voltar() -> void:
	if not personagem.is_empty():
		SaveSystem.salvar(personagem)
	get_tree().change_scene_to_file(CENA_REINO)


func _unhandled_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.keycode == KEY_ESCAPE:
		_voltar()
		get_viewport().set_input_as_handled()
