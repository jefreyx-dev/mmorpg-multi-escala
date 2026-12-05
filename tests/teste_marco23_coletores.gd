# Teste do Marco 23: planeta em estilo RTS e NPCs coletores.
# Cobre os dados, a normalização, a produção em tempo real, a forja, a
# criação de coletores, o bônus de farm, a persistência e a integração no
# mundo (coletores visíveis, HUD, tecla G, painel RTS e zoom).
extends SceneTree

const Reino = preload("res://scripts/reino_system.gd")
const Profissoes = preload("res://scripts/profession_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	await _run()
	print("RESULTADO: %d falha(s)" % falhas)
	quit(1 if falhas > 0 else 0)


func _personagem(raca_id: String = "elfos", deus: bool = true) -> Dictionary:
	var personagem := {
		"nome": "Aurora", "raca_id": raca_id, "raca": "Elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"multiplicadores": {
			"forca": 1.0, "destreza": 2.0, "inteligencia": 1.5,
			"vitalidade": 1.0, "sabedoria": 1.0, "carisma": 1.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 200, "gloria": 0, "marco10_migrado": true,
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": raca_id,
			"deus": "Sylvana, a Flecheira", "em": 1,
		}
		personagem["deus"] = true
	return personagem


func _run() -> void:
	_testar_dados()
	_testar_normalizacao()
	_testar_producao()
	_testar_criacao()
	_testar_bonus_farm()
	_testar_persistencia()
	await _testar_mundo_deus()
	await _testar_mundo_sem_deus()


func _testar_dados() -> void:
	var dados := Reino.carregar_dados()
	_verificar(Reino.recursos(dados).size() == 4, "dados listam 4 recursos")
	var ids: Dictionary = {}
	for entrada in Reino.recursos(dados):
		if entrada is Dictionary:
			ids[str((entrada as Dictionary).get("id", ""))] = true
	_verificar(ids.has("madeira") and ids.has("comida") and ids.has("ouro") and ids.has("mana"),
		"recursos são madeira, comida, ouro e mana")
	_verificar(Reino.coletores_disponiveis(dados).size() == 4, "dados listam 4 tipos de coletores")
	var tipos: Dictionary = {}
	for entrada in Reino.coletores_disponiveis(dados):
		if not entrada is Dictionary:
			continue
		var tipo: Dictionary = entrada
		tipos[str(tipo.get("id", ""))] = true
		_verificar(not Reino.recurso(dados, str(tipo.get("recurso", ""))).is_empty(),
			"coletor %s produz um recurso válido" % str(tipo.get("id", "")))
		_verificar(float(tipo.get("producao", 0.0)) > 0.0,
			"coletor %s tem produção positiva" % str(tipo.get("id", "")))
		_verificar(tipo.get("custo") is Dictionary and not (tipo.get("custo") as Dictionary).is_empty(),
			"coletor %s tem custo" % str(tipo.get("id", "")))
	_verificar(tipos.size() == 4, "os ids dos coletores são únicos")
	_verificar(int(Reino.regra(dados, "populacao_base", 0.0)) >= 4,
		"o planeta começa com população suficiente")
	_verificar(Reino.coletor_tipo(dados, "inexistente").is_empty(),
		"coletor desconhecido devolve vazio")


func _testar_normalizacao() -> void:
	var vazio := {}
	Reino.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Reino.normalizar_personagem(heroi)
	_verificar(heroi.get("reino") is Dictionary, "normalização cria o reino")
	_verificar(Reino.populacao(heroi) == 0, "reino novo começa sem coletores")
	_verificar(Reino.populacao_maxima(heroi) == 6, "população máxima é 6")
	_verificar(Reino.lista_coletores(heroi).is_empty(), "lista de coletores começa vazia")
	var atuais := Reino.recursos_atuais(heroi)
	for rid in ["madeira", "comida", "ouro", "mana"]:
		_verificar(float(atuais.get(rid, -1.0)) >= 0.0, "recurso %s existe no reino" % rid)
	_verificar(float(Reino.forja(heroi).get("madeira", -1.0)) >= 0.0,
		"forja existe e começa em zero")
	_verificar(float(Reino.reino(heroi).get("ultima_producao", 0.0)) > 0.0,
		"reino novo guarda o instante da última produção")

	var antes := float(Reino.recursos_atuais(heroi).get("madeira", 0.0))
	Reino.normalizar_personagem(heroi)
	_verificar(is_equal_approx(float(Reino.recursos_atuais(heroi).get("madeira", 0.0)), antes),
		"normalizar de novo não duplica recursos")

	# Coletor corrompido é descartado.
	heroi["reino"]["coletores"] = [{"tipo": "", "nivel": -2}, {"tipo": "lenhador", "nivel": 0}]
	Reino.normalizar_personagem(heroi)
	_verificar(Reino.populacao(heroi) == 1, "coletor inválido é descartado")
	_verificar(int(Reino.lista_coletores(heroi)[0].get("nivel", 0)) == 1,
		"nível do coletor é corrigido para 1")


func _testar_producao() -> void:
	var heroi := _personagem()
	Reino.normalizar_personagem(heroi)
	var reino := Reino.reino(heroi)
	reino["coletores"] = [
		{"id": "lenhador_1", "tipo": "lenhador", "nivel": 1, "criado_em": 0},
		{"id": "garimpeiro_1", "tipo": "garimpeiro", "nivel": 1, "criado_em": 0},
	]
	reino["ultima_producao"] = 1000.0
	var antes_madeira := float(Reino.recursos_atuais(heroi).get("madeira", 0.0))
	var antes_ouro := float(Reino.recursos_atuais(heroi).get("ouro", 0.0))
	var resultado := Reino.produzir(heroi, 1060.0)
	_verificar(bool(resultado.get("ok", false)), "produzir 60 s funciona")
	var ganhos_variant: Variant = resultado.get("ganhos", {})
	var ganhos: Dictionary = ganhos_variant if ganhos_variant is Dictionary else {}
	_verificar(is_equal_approx(float(ganhos.get("madeira", 0.0)), 6.0),
		"lenhador produz 6 madeira por minuto")
	_verificar(is_equal_approx(float(ganhos.get("ouro", 0.0)), 3.0),
		"garimpeiro produz 3 ouro por minuto")
	var depois_madeira := float(Reino.recursos_atuais(heroi).get("madeira", 0.0))
	var depois_ouro := float(Reino.recursos_atuais(heroi).get("ouro", 0.0))
	_verificar(is_equal_approx(depois_madeira - antes_madeira, 4.5),
		"75% da madeira fica no reino")
	_verificar(is_equal_approx(depois_ouro - antes_ouro, 2.25),
		"75% do ouro fica no reino")
	_verificar(is_equal_approx(float(Reino.forja(heroi).get("madeira", 0.0)), 1.5),
		"25% da madeira abastece a forja")
	_verificar(is_equal_approx(float(Reino.forja(heroi).get("ouro", 0.0)), 0.75),
		"25% do ouro abastece a forja")
	_verificar(float(Reino.forja(heroi).get("comida", -1.0)) < 0.0,
		"comida não vai para a forja")

	var sem_tempo := Reino.produzir(heroi, 1060.0)
	_verificar(not bool(sem_tempo.get("ok", true)), "produzir sem tempo não acumula")

	# Tempo offline é limitado.
	reino["ultima_producao"] = 0.0
	var offline := Reino.produzir(heroi, 999999.0)
	_verificar(not bool(offline.get("ok", true)) or float(offline.get("segundos", 0.0)) <= 28800.0,
		"produção offline respeita o limite de tempo")


func _testar_criacao() -> void:
	var heroi := _personagem()
	Reino.normalizar_personagem(heroi)
	var agora := 5000.0
	var ouro_antes := float(Reino.recursos_atuais(heroi).get("ouro", 0.0))
	var resultado := Reino.criar_coletor(heroi, "lenhador", agora)
	_verificar(bool(resultado.get("ok", false)), "criar lenhador funciona")
	_verificar(Reino.populacao(heroi) == 1, "população sobe para 1")
	_verificar(float(Reino.recursos_atuais(heroi).get("ouro", 0.0)) < ouro_antes,
		"custo em ouro é descontado")
	var lista := Reino.lista_coletores(heroi)
	_verificar(str(lista[0].get("tipo", "")) == "lenhador", "coletor guarda o tipo")
	_verificar(str(lista[0].get("id", "")).begins_with("lenhador_"), "coletor tem id próprio")
	_verificar(not bool(Reino.criar_coletor(heroi, "inexistente", agora).get("ok", true)),
		"tipo desconhecido não é criado")

	# Recursos de sobra para chegar ao limite de população.
	var atuais := Reino.recursos_atuais(heroi)
	atuais["ouro"] = 1000.0
	atuais["madeira"] = 1000.0
	atuais["comida"] = 1000.0
	for _i in 5:
		Reino.criar_coletor(heroi, "lenhador", agora)
	_verificar(Reino.populacao(heroi) == 6, "população chega ao limite de 6")
	var cheio := Reino.criar_coletor(heroi, "lenhador", agora)
	_verificar(not bool(cheio.get("ok", true)), "criar acima do limite falha")
	_verificar(str(cheio.get("texto", "")).contains("Limite"), "falha explica o limite")

	var pobre := _personagem()
	Reino.normalizar_personagem(pobre)
	var atuais_pobre := Reino.recursos_atuais(pobre)
	for rid in atuais_pobre.keys():
		atuais_pobre[rid] = 0.0
	var sem := Reino.criar_coletor(pobre, "lenhador", agora)
	_verificar(not bool(sem.get("ok", true)), "criar sem recursos falha")
	_verificar(str(sem.get("texto", "")).contains("Recursos insuficientes"),
		"falha explica os recursos que faltam")


func _testar_bonus_farm() -> void:
	var dados_prof := Profissoes.carregar_dados()
	var sem := _personagem()
	Reino.normalizar_personagem(sem)
	var com := _personagem()
	Reino.normalizar_personagem(com)
	var reino := Reino.reino(com)
	reino["coletores"] = [
		{"id": "lenhador_1", "tipo": "lenhador", "nivel": 1, "criado_em": 0},
		{"id": "fazendeiro_1", "tipo": "fazendeiro", "nivel": 1, "criado_em": 0},
	]
	var mult_sem := Profissoes.multiplicador_coleta(sem, dados_prof, "lenha")
	var mult_com := Profissoes.multiplicador_coleta(com, dados_prof, "lenha")
	_verificar(mult_com > mult_sem, "coletores aumentam o multiplicador de coleta")
	_verificar(absf(mult_com / mult_sem - 1.04) < 0.001,
		"2 coletores dão +4% de farm")
	_verificar(absf(Reino.bonus_farm(com) - 0.04) < 0.0001, "bônus de farm do reino é 4%")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	Reino.normalizar_personagem(heroi)
	var atuais := Reino.recursos_atuais(heroi)
	atuais["ouro"] = 100.0
	var resultado := Reino.criar_coletor(heroi, "lenhador", Time.get_unix_time_from_system())
	_verificar(bool(resultado.get("ok", false)), "coletor é criado antes de salvar")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Reino.normalizar_personagem(salvo)
	_verificar(Reino.populacao(salvo) == 1, "save guarda o coletor")
	_verificar(str(Reino.lista_coletores(salvo)[0].get("tipo", "")) == "lenhador",
		"save guarda o tipo do coletor")
	_verificar(float(Reino.recursos_atuais(salvo).get("ouro", 0.0)) >= 0.0,
		"save guarda os recursos do reino")


func _testar_mundo_deus() -> void:
	var heroi := _personagem("elfos", true)
	Reino.normalizar_personagem(heroi)
	var atuais := Reino.recursos_atuais(heroi)
	atuais["ouro"] = 200.0
	atuais["madeira"] = 200.0
	atuais["comida"] = 200.0
	var agora := Time.get_unix_time_from_system()
	for tipo_id in ["lenhador", "fazendeiro", "garimpeiro", "canalizador"]:
		Reino.criar_coletor(heroi, tipo_id, agora)
	SaveSystem.salvar(heroi)

	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(cena.coletores_mundo.size() == 4, "mundo cria os 4 coletores do save")
	if cena.coletores_mundo.size() > 0:
		var coletor: Node = cena.coletores_mundo[0]
		_verificar(_contem_label3d(coletor, "Lenhador"), "coletor tem rótulo com o tipo")
		_verificar(coletor.global_position.distance_to(cena.base_mundo.global_position) < 8.0,
			"coletor fica perto da base do Deus")
	_verificar(str(cena.rotulo_reino_hud.text).contains("Reino"),
		"HUD mostra o reino para o Deus")

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(bool(cena.get("_reino_aberto")), "G abre o painel do reino")
	_verificar(cena.painel_reino.visible, "painel do reino aparece")
	_verificar(cena.lista_reino_coletores.get_child_count() == 4,
		"painel lista os 4 tipos de coletores")
	_verificar(bool(cena.camera_rig.get("_zoom_reino_ativo")), "painel usa o zoom RTS")
	_verificar(str(cena.rotulo_reino_recursos.text).contains("Coletores: 4/6"),
		"painel mostra a população de coletores")

	var antes_pop := Reino.populacao(cena.personagem)
	cena.call("_ao_criar_coletor", "lenhador")
	await process_frame
	_verificar(Reino.populacao(cena.personagem) == antes_pop + 1, "painel cria coletor")
	_verificar(cena.coletores_mundo.size() == antes_pop + 1, "coletor novo aparece no mundo")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("criado"), "painel avisa a criação")

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(not bool(cena.get("_reino_aberto")), "G fecha o painel do reino")
	_verificar(not cena.painel_reino.visible, "painel do reino some com G")
	_verificar(not bool(cena.camera_rig.get("_zoom_reino_ativo")), "fechar o reino sai do zoom RTS")

	cena.queue_free()
	await process_frame


func _testar_mundo_sem_deus() -> void:
	var comum := _personagem("humanos", false)
	SaveSystem.salvar(comum)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(cena.coletores_mundo.is_empty(), "personagem que não é Deus não tem coletores")
	_verificar(str(cena.rotulo_reino_hud.text).is_empty(), "HUD do reino fica vazio para não-Deus")
	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(not bool(cena.get("_reino_aberto")), "não-Deus não abre o painel do reino")
	_verificar(str(cena.rotulo_mensagem_farm.text).contains("Deus"),
		"aviso explica que só um Deus governa o planeta")

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))


func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento


func _contem_label3d(no: Node, texto: String) -> bool:
	if no is Label3D and (no as Label3D).text.contains(texto):
		return true
	for filho in no.get_children():
		if _contem_label3d(filho, texto):
			return true
	return false
