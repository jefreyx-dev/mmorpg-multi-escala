# Marcos 58–60: painel do Observatório de Aether.
# Fantasia medieval de gestão cósmica: constelações, fé, terraformação e vida.
# A cena é autônoma (carrega e salva o personagem) e volta ao mapa de
# constelações existente. Nada aqui depende de nave espacial.
extends Control

const Cosmos = preload("res://scripts/cosmos_system.gd")
const Profundo = preload("res://scripts/cosmos_depth_system.gd")
const Codex = preload("res://scripts/codex_system.gd")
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
var seletor_planeta: OptionButton
var seletor_destino: OptionButton
var seletor_deus: OptionButton
var seletor_catastrofe: OptionButton
var seletor_reliquia: OptionButton
var caixa_contra: CheckBox
var rotulo_universo: Label
var rotulo_cronicas: Label
var lista_rotas: HFlowContainer
var planetas_ids: Array = []
var deuses_ids: Array = []
var reliquias_ids: Array = []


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
	Profundo.normalizar_personagem(personagem, dados_cosmos)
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

	# Marcos 61–69: vida, templos, catástrofes, rotas, diplomacia e finais.
	var separador_profundo := HSeparator.new()
	conteudo.add_child(separador_profundo)
	var titulo_profundo := Label.new()
	titulo_profundo.text = "Vida, fé e destino"
	titulo_profundo.add_theme_font_size_override("font_size", 20)
	titulo_profundo.add_theme_color_override("font_color", Color("9fe6b0"))
	conteudo.add_child(titulo_profundo)

	var linha_seletor := HBoxContainer.new()
	linha_seletor.add_theme_constant_override("separation", 8)
	var rotulo_planeta := Label.new()
	rotulo_planeta.text = "Planeta:"
	linha_seletor.add_child(rotulo_planeta)
	seletor_planeta = OptionButton.new()
	seletor_planeta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_seletor.add_child(seletor_planeta)
	_adicionar_botao(linha_seletor, "Visitar e ler o legado", _ao_visitar_planeta)
	conteudo.add_child(linha_seletor)

	var botoes_especies := HFlowContainer.new()
	botoes_especies.add_theme_constant_override("h_separation", 6)
	botoes_especies.add_theme_constant_override("v_separation", 6)
	for entrada in Profundo.especies(dados_cosmos):
		if entrada is Dictionary:
			var modelo: Dictionary = entrada
			_adicionar_botao(botoes_especies, "Semear %s" % str(modelo.get("nome", "")),
				_semear_especie.bind(str(modelo.get("id", ""))))
	conteudo.add_child(botoes_especies)

	var botoes_fe := HFlowContainer.new()
	botoes_fe.add_theme_constant_override("h_separation", 6)
	botoes_fe.add_theme_constant_override("v_separation", 6)
	_adicionar_botao(botoes_fe, "Construir templo", _ao_templo)
	_adicionar_botao(botoes_fe, "Milagre", _ao_milagre)
	_adicionar_botao(botoes_fe, "Cisma", _ao_cisma)
	_adicionar_botao(botoes_fe, "Disputar templo", _ao_disputar_templo)
	conteudo.add_child(botoes_fe)

	var linha_catastrofe := HBoxContainer.new()
	linha_catastrofe.add_theme_constant_override("separation", 6)
	seletor_catastrofe = OptionButton.new()
	seletor_catastrofe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for entrada in dados_cosmos.get("catastrofes", []):
		if entrada is Dictionary:
			seletor_catastrofe.add_item(str(entrada.get("nome", entrada.get("id", ""))))
	linha_catastrofe.add_child(seletor_catastrofe)
	caixa_contra = CheckBox.new()
	caixa_contra.text = "Contra-medida"
	linha_catastrofe.add_child(caixa_contra)
	_adicionar_botao(linha_catastrofe, "Lançar catástrofe", _ao_catastrofe)
	conteudo.add_child(linha_catastrofe)

	var linha_rota := HBoxContainer.new()
	linha_rota.add_theme_constant_override("separation", 6)
	var rotulo_destino := Label.new()
	rotulo_destino.text = "Rota até:"
	linha_rota.add_child(rotulo_destino)
	seletor_destino = OptionButton.new()
	seletor_destino.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_rota.add_child(seletor_destino)
	_adicionar_botao(linha_rota, "Abrir rota", _ao_criar_rota)
	conteudo.add_child(linha_rota)
	lista_rotas = HFlowContainer.new()
	lista_rotas.add_theme_constant_override("h_separation", 6)
	lista_rotas.add_theme_constant_override("v_separation", 6)
	conteudo.add_child(lista_rotas)

	var linha_diplomacia := HBoxContainer.new()
	linha_diplomacia.add_theme_constant_override("separation", 6)
	seletor_deus = OptionButton.new()
	seletor_deus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for deus in Profundo.deuses_lista():
		if deus is Dictionary:
			deuses_ids.append(str(deus.get("id", "")))
			seletor_deus.add_item(str(deus.get("nome", deus.get("id", ""))))
	linha_diplomacia.add_child(seletor_deus)
	_adicionar_botao(linha_diplomacia, "Presente", _ao_presente)
	_adicionar_botao(linha_diplomacia, "Tratado", _ao_tratado)
	_adicionar_botao(linha_diplomacia, "Guerra de fé", _ao_guerra_fe)
	conteudo.add_child(linha_diplomacia)

	var linha_reliquia := HBoxContainer.new()
	linha_reliquia.add_theme_constant_override("separation", 6)
	seletor_reliquia = OptionButton.new()
	seletor_reliquia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for entrada in dados_cosmos.get("templos", {}).get("relics", []):
		if entrada is Dictionary:
			reliquias_ids.append(str(entrada.get("id", "")))
			seletor_reliquia.add_item(str(entrada.get("nome", entrada.get("id", ""))))
	linha_reliquia.add_child(seletor_reliquia)
	_adicionar_botao(linha_reliquia, "Tomar relíquia", _ao_reliquia)
	conteudo.add_child(linha_reliquia)

	var botoes_finais := HFlowContainer.new()
	botoes_finais.add_theme_constant_override("h_separation", 6)
	botoes_finais.add_theme_constant_override("v_separation", 6)
	_adicionar_botao(botoes_finais, "Verificar final", _ao_verificar_final)
	_adicionar_botao(botoes_finais, "Gravar legado", _ao_legado)
	_adicionar_botao(botoes_finais, "Bônus cruzado", _ao_bonus_cruzado)
	conteudo.add_child(botoes_finais)

	rotulo_universo = Label.new()
	rotulo_universo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo_universo.add_theme_color_override("font_color", Color("cfd8e6"))
	conteudo.add_child(rotulo_universo)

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
	_atualizar_seletores()
	if rotulo_universo != null:
		rotulo_universo.text = Profundo.painel_universo(personagem, dados_cosmos)
	_reconstruir_rotas()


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


func _atualizar_seletores() -> void:
	if seletor_planeta == null:
		return
	var indice_planeta := seletor_planeta.selected
	var indice_destino := seletor_destino.selected if seletor_destino != null else 0
	planetas_ids.clear()
	seletor_planeta.clear()
	if seletor_destino != null:
		seletor_destino.clear()
	for planeta in Cosmos.planetas(personagem):
		if not planeta is Dictionary:
			continue
		var planeta_id := str(planeta.get("id", ""))
		planetas_ids.append(planeta_id)
		var sufixo := " (desfeito)" if bool(planeta.get("destruido", false)) else ""
		seletor_planeta.add_item(str(planeta.get("nome", planeta_id)) + sufixo)
		if seletor_destino != null and not bool(planeta.get("destruido", false)):
			seletor_destino.add_item(str(planeta.get("nome", planeta_id)))
	if seletor_planeta.item_count > 0:
		seletor_planeta.selected = clampi(indice_planeta, 0, seletor_planeta.item_count - 1)
	if seletor_destino != null and seletor_destino.item_count > 0:
		seletor_destino.selected = clampi(indice_destino, 0, seletor_destino.item_count - 1)


func _planeta_selecionado() -> String:
	if seletor_planeta == null or seletor_planeta.item_count <= 0:
		return ""
	var indice := clampi(seletor_planeta.selected, 0, planetas_ids.size() - 1)
	return str(planetas_ids[indice]) if indice < planetas_ids.size() else ""


func _destino_selecionado() -> String:
	var vivos := Cosmos.planetas_vivos(personagem)
	if seletor_destino == null or seletor_destino.item_count <= 0 or vivos.is_empty():
		return ""
	var indice := clampi(seletor_destino.selected, 0, vivos.size() - 1)
	return str((vivos[indice] as Dictionary).get("id", ""))


func _deus_selecionado() -> String:
	if seletor_deus == null or seletor_deus.item_count <= 0:
		return ""
	var indice := clampi(seletor_deus.selected, 0, deuses_ids.size() - 1)
	return str(deuses_ids[indice]) if indice < deuses_ids.size() else ""


func _reliquia_selecionada() -> String:
	if seletor_reliquia == null or seletor_reliquia.item_count <= 0:
		return ""
	var indice := clampi(seletor_reliquia.selected, 0, reliquias_ids.size() - 1)
	return str(reliquias_ids[indice]) if indice < reliquias_ids.size() else ""


func _semear_especie(especie_id: String) -> void:
	_finalizar_acao(Profundo.semear_especie(personagem, _planeta_selecionado(), especie_id, dados_cosmos))


func _ao_templo() -> void:
	_finalizar_acao(Profundo.construir_templo(personagem, _planeta_selecionado(), dados_cosmos))


func _ao_milagre() -> void:
	_finalizar_acao(Profundo.milagre(personagem, _planeta_selecionado(), dados_cosmos))


func _ao_cisma() -> void:
	_finalizar_acao(Profundo.cisma(personagem, _planeta_selecionado(), dados_cosmos))


func _ao_disputar_templo() -> void:
	_finalizar_acao(Profundo.disputar_templo(personagem, _planeta_selecionado(), 20.0, dados_cosmos))


# Marco 69 + 37: visitar o planeta mostra o legado da Fase 1/2 e registra a
# entrada no codex. O planeta gerado pode não ter entrada fixa; nesse caso o
# registro é ignorado sem quebrar a visita.
func _ao_visitar_planeta() -> void:
	var planeta_id := _planeta_selecionado()
	if planeta_id.is_empty():
		_finalizar_acao({"ok": false, "texto": "Escolha um planeta primeiro."})
		return
	var resultado := Profundo.visitar_planeta(personagem, planeta_id)
	var dados_codex := Codex.carregar_dados()
	Codex.normalizar_personagem(personagem, dados_codex)
	Codex.registrar_planeta(personagem, planeta_id, dados_codex)
	Codex.registrar_planeta(personagem, "planeta_inicial", dados_codex)
	_finalizar_acao(resultado)


func _ao_catastrofe() -> void:
	var catastrofes: Array = dados_cosmos.get("catastrofes", [])
	if catastrofes.is_empty() or seletor_catastrofe == null:
		return
	var indice := clampi(seletor_catastrofe.selected, 0, catastrofes.size() - 1)
	var modelo: Dictionary = catastrofes[indice]
	var contra := str(modelo.get("contra", "")) if caixa_contra != null and caixa_contra.button_pressed else ""
	_finalizar_acao(Profundo.catastrofe(
		personagem, _planeta_selecionado(), str(modelo.get("id", "")), contra, dados_cosmos
	))


func _ao_criar_rota() -> void:
	_finalizar_acao(Profundo.criar_rota(
		personagem, _planeta_selecionado(), _destino_selecionado(), "caravana", dados_cosmos
	))


func _reconstruir_rotas() -> void:
	if lista_rotas == null:
		return
	for filho in lista_rotas.get_children():
		lista_rotas.remove_child(filho)
		filho.queue_free()
	var rotas: Array = Profundo._estado(personagem).get("rotas", [])
	for rota in rotas:
		if not rota is Dictionary:
			continue
		var rota_id := str(rota.get("id", ""))
		var bloqueada := bool(rota.get("bloqueada", false))
		_adicionar_botao(lista_rotas, "Avançar %s" % rota_id, _ao_avancar_rota.bind(rota_id))
		_adicionar_botao(lista_rotas, "%s %s" % ["Reabrir" if bloqueada else "Bloquear", rota_id],
			_ao_bloquear_rota.bind(rota_id, not bloqueada))


func _ao_avancar_rota(rota_id: String) -> void:
	_finalizar_acao(Profundo.avancar_rota(personagem, rota_id, dados_cosmos))


func _ao_bloquear_rota(rota_id: String, bloquear: bool) -> void:
	_finalizar_acao(Profundo.bloquear_rota(personagem, rota_id, bloquear))


func _ao_presente() -> void:
	_finalizar_acao(Profundo.presente_cosmico(personagem, _deus_selecionado(), 60, dados_cosmos))


func _ao_tratado() -> void:
	_finalizar_acao(Profundo.tratado_cosmico(personagem, _deus_selecionado(), dados_cosmos))


func _ao_guerra_fe() -> void:
	_finalizar_acao(Profundo.guerra_de_fe(personagem, _deus_selecionado(), dados_cosmos))


func _ao_reliquia() -> void:
	_finalizar_acao(Profundo.tomar_reliquia(
		personagem, _planeta_selecionado(), _reliquia_selecionada(), dados_cosmos
	))


func _ao_verificar_final() -> void:
	_finalizar_acao(Profundo.verificar_final(personagem, dados_cosmos))


func _ao_legado() -> void:
	_finalizar_acao(Profundo.garantir_legado(personagem, dados_cosmos))


func _ao_bonus_cruzado() -> void:
	var bonus := Profundo.bonus_cruzado(personagem)
	_finalizar_acao({
		"ok": true,
		"texto": "Bônus cruzado: +%d fé e +%d defesa no reino." % [
			roundi(float(bonus.get("bonus_fe", 0.0))), roundi(float(bonus.get("bonus_defesa", 0.0)))
		],
	})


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
