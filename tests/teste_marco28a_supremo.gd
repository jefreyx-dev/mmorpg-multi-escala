# Teste do Marco 28A: árvore interna do Supremo NPC (Fase 3).
# Cobre os dados, a normalização, a Glória por arma/tributo, a coleta de
# cosmos/poeira, os custos e a evolução dos ranks, a escala/frequência dos
# eventos, o disparo de eventos, a decisão autônoma do Supremo, os textos
# read-only, a persistência e a integração no painel do reino/HUD.
extends SceneTree

const Supremo = preload("res://scripts/supremo_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")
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


func _personagem(deus: bool = true) -> Dictionary:
	var personagem := {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 200, "gloria": 0, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": "elfos",
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _dar_recursos(heroi: Dictionary) -> void:
	Supremo.normalizar_personagem(heroi)
	Supremo.registrar_coleta(heroi, 1000.0, 1000.0)
	Supremo.registrar_tributo(heroi, 10000.0, 1000.0)
	for i in 10:
		Supremo.registrar_arma_suprema(heroi, 1000.0)


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_normalizacao()
	_testar_gloria()
	_testar_tributo()
	_testar_coleta()
	_testar_arvore()
	_testar_escala_frequencia()
	_testar_eventos()
	_testar_decisao()
	_testar_textos()
	_testar_persistencia()
	await _testar_mundo()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Supremo.carregar_dados()
	_verificar(not dados.is_empty(), "os dados do Supremo carregam")
	var sup := Supremo.supremo(dados)
	_verificar(str(sup.get("id", "")) == "supremo_unico", "o Supremo é único")
	_verificar(str(sup.get("perfil_raca", "")) == "humanos",
		"o Supremo tem um perfil de raça")
	_verificar(Supremo.regra(dados, "gloria_por_arma", 0.0) > 0.0,
		"há Glória por arma suprema")
	_verificar(Supremo.regra(dados, "armas_por_dia", 0.0) > 0.0,
		"há teto diário de armas")
	_verificar(Supremo.regra(dados, "intervalo_decisao", 0.0) > 0.0,
		"há intervalo de decisão da IA")

	var lista := Supremo.ramos(dados)
	_verificar(lista.size() == 5, "a árvore tem cinco ramos")
	var ids: Dictionary = {}
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var rid := str(ramo.get("id", ""))
		ids[rid] = true
		_verificar(not rid.is_empty(), "ramo tem id")
		_verificar(not str(ramo.get("nome", "")).is_empty(), "ramo %s tem nome" % rid)
		_verificar(Supremo.ranks_do_ramo(ramo).size() == 3, "ramo %s tem três ranks" % rid)
	for esperado in ["forja_suprema", "mobs_galacticos", "decretos", "armadilhas", "destruicao"]:
		_verificar(ids.has(esperado), "a árvore tem o ramo %s" % esperado)

	var eventos := Supremo.eventos(dados)
	_verificar(eventos.size() == 5, "há cinco eventos definidos")
	for entrada in eventos:
		if not entrada is Dictionary:
			continue
		var evento: Dictionary = entrada
		var eid := str(evento.get("id", ""))
		_verificar(not eid.is_empty(), "evento tem id")
		_verificar(not str(evento.get("ramo", "")).is_empty(), "evento %s tem ramo" % eid)
		_verificar(float(evento.get("recarga", 0.0)) > 0.0, "evento %s tem recarga" % eid)

	var perfil := Supremo.perfil_furia_bencao(dados)
	_verificar((perfil.get("furia", []) as Array).size() > 0, "o perfil tem fontes de Fúria")
	_verificar((perfil.get("bencao", []) as Array).size() > 0, "o perfil tem fontes de Bênção")


func _testar_normalizacao() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var estado := Supremo.estado(heroi)
	_verificar(is_zero_approx(float(estado.get("gloria", -1.0))), "save novo começa sem Glória")
	_verificar(is_zero_approx(float(estado.get("cosmos", -1.0))), "save novo começa sem cosmos")
	_verificar(is_zero_approx(float(estado.get("poeira", -1.0))), "save novo começa sem poeira")
	_verificar(int(estado.get("armas_hoje", -1)) == 0, "save novo começa sem armas hoje")
	_verificar(int(estado.get("dia", -1)) == 0, "save novo começa no dia zero")
	var ranks: Dictionary = estado.get("ranks", {})
	_verificar(ranks.size() == 5, "o estado cria os cinco ramos")
	for chave in ranks.keys():
		_verificar(int(ranks[chave]) == 0, "ramo %s começa no rank zero" % str(chave))
	_verificar((estado.get("historico", []) as Array).is_empty(),
		"save novo começa sem histórico")
	_verificar(int(estado.get("ultima_decisao", -1)) == 0,
		"save novo começa sem decisão")


func _testar_gloria() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var dados := Supremo.carregar_dados()
	var por_arma := Supremo.regra(dados, "gloria_por_arma", 25.0)
	var primeira := Supremo.registrar_arma_suprema(heroi, 1000.0, dados)
	_verificar(bool(primeira.get("ok", false)), "a primeira arma suprema é registrada")
	_verificar(is_equal_approx(Supremo.gloria(heroi), por_arma),
		"a arma soma a Glória configurada")
	_verificar(Supremo.armas_hoje(heroi) == 1, "o contador diário de armas sobe")

	var limite := int(Supremo.regra(dados, "armas_por_dia", 10.0))
	for i in range(1, limite):
		Supremo.registrar_arma_suprema(heroi, 1000.0, dados)
	_verificar(Supremo.armas_hoje(heroi) == limite, "o Supremo forja até o teto diário")
	var excedente := Supremo.registrar_arma_suprema(heroi, 1000.0, dados)
	_verificar(not bool(excedente.get("ok", true)), "o teto diário bloqueia a próxima arma")

	# No dia seguinte o contador zera e o Supremo volta a forjar.
	var proximo_dia := Supremo.registrar_arma_suprema(heroi, 1000.0 + 86400.0, dados)
	_verificar(bool(proximo_dia.get("ok", false)), "no dia seguinte o teto é renovado")
	_verificar(Supremo.armas_hoje(heroi) == 1, "o contador diário recomeça")

	# O teto de armas cresce com o rank da Forja Suprema.
	var forjador := _personagem()
	_dar_recursos(forjador)
	Supremo.avancar_rank(forjador, "forja_suprema", 1000.0, dados)
	_verificar(Supremo.armas_por_dia(forjador, dados) > limite,
		"o rank da Forja Suprema aumenta as armas por dia")


func _testar_tributo() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var dados := Supremo.carregar_dados()
	var taxa := Supremo.regra(dados, "gloria_por_tributo", 0.1)
	var teto := Supremo.regra(dados, "teto_gloria_tributo_dia", 200.0)
	var resultado := Supremo.registrar_tributo(heroi, 100.0, 1000.0, dados)
	_verificar(bool(resultado.get("ok", false)), "o tributo vira Glória")
	_verificar(is_equal_approx(Supremo.gloria(heroi), 100.0 * taxa),
		"a conversão usa a taxa configurada")

	var grande := Supremo.registrar_tributo(heroi, 10000.0, 1000.0, dados)
	_verificar(bool(grande.get("ok", false)), "o tributo grande é aceito até o teto")
	_verificar(is_equal_approx(Supremo.gloria(heroi), teto),
		"o tributo respeita o teto diário de Glória")
	var bloqueado := Supremo.registrar_tributo(heroi, 100.0, 1000.0, dados)
	_verificar(not bool(bloqueado.get("ok", true)), "o teto diário bloqueia novo tributo")


func _testar_coleta() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var resultado := Supremo.registrar_coleta(heroi, 12.0, 34.0)
	_verificar(bool(resultado.get("ok", false)), "a coleta de recursos é registrada")
	_verificar(is_equal_approx(Supremo.cosmos(heroi), 12.0), "o cosmos é somado")
	_verificar(is_equal_approx(Supremo.poeira(heroi), 34.0), "a poeira estelar é somada")
	Supremo.registrar_coleta(heroi, -5.0, -5.0)
	_verificar(is_equal_approx(Supremo.cosmos(heroi), 12.0),
		"a coleta negativa não reduz o estoque")
	_verificar(is_equal_approx(Supremo.poeira(heroi), 34.0),
		"a poeira negativa não reduz o estoque")


func _testar_arvore() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var dados := Supremo.carregar_dados()

	var sem_recursos := Supremo.pode_avancar_rank(heroi, "forja_suprema", dados)
	_verificar(not bool(sem_recursos.get("ok", true)),
		"sem recursos o Supremo não evolui a árvore")
	_verificar(str(sem_recursos.get("texto", "")).contains("Glória"),
		"o aviso explica a falta de Glória")

	_dar_recursos(heroi)
	var pronto := Supremo.pode_avancar_rank(heroi, "forja_suprema", dados)
	_verificar(bool(pronto.get("ok", false)), "com recursos o rank fica disponível")
	var custo: Dictionary = pronto.get("custo", {})
	_verificar(float(custo.get("gloria", 0.0)) > 0.0, "o rank tem custo de Glória")
	_verificar(float(custo.get("cosmos", 0.0)) > 0.0, "o rank tem custo de cosmos")
	_verificar(float(custo.get("poeira", 0.0)) > 0.0, "o rank tem custo de poeira")

	var gloria_antes := Supremo.gloria(heroi)
	var cosmos_antes := Supremo.cosmos(heroi)
	var poeira_antes := Supremo.poeira(heroi)
	var evolucao := Supremo.avancar_rank(heroi, "forja_suprema", 1000.0, dados)
	_verificar(bool(evolucao.get("ok", false)), "o Supremo evolui o primeiro rank")
	_verificar(Supremo.rank_atual(heroi, "forja_suprema") == 1,
		"o rank da Forja Suprema sobe para 1")
	_verificar(Supremo.gloria(heroi) < gloria_antes, "a Glória é gasta")
	_verificar(Supremo.cosmos(heroi) < cosmos_antes, "o cosmos é gasto")
	_verificar(Supremo.poeira(heroi) < poeira_antes, "a poeira é gasta")

	var segundo := Supremo.avancar_rank(heroi, "forja_suprema", 1000.0, dados)
	_verificar(bool(segundo.get("ok", false)), "o Supremo evolui o segundo rank")
	_verificar(Supremo.rank_atual(heroi, "forja_suprema") == 2,
		"o rank da Forja Suprema sobe para 2")
	var terceiro := Supremo.avancar_rank(heroi, "forja_suprema", 1000.0, dados)
	_verificar(not bool(terceiro.get("ok", true)),
		"sem Glória suficiente o terceiro rank é bloqueado")

	var melhor := Supremo.melhor_ramo(heroi, dados)
	_verificar(not melhor.is_empty(), "a IA encontra um ramo acessível")
	_verificar(not str(melhor.get("ramo_id", "")).is_empty(),
		"a escolha da IA identifica o ramo")

	# Completar um ramo bloqueia novos ranks nele.
	var completo := _personagem()
	_dar_recursos(completo)
	Supremo.registrar_coleta(completo, 2000.0, 2000.0)
	for i in 10:
		Supremo.registrar_arma_suprema(completo, 1000.0 + 86400.0)
	Supremo.avancar_rank(completo, "forja_suprema", 1000.0, dados)
	Supremo.avancar_rank(completo, "forja_suprema", 1000.0, dados)
	Supremo.avancar_rank(completo, "forja_suprema", 1000.0, dados)
	_verificar(Supremo.rank_atual(completo, "forja_suprema") == 3,
		"o ramo pode chegar ao rank máximo")
	var completo_checagem := Supremo.pode_avancar_rank(completo, "forja_suprema", dados)
	_verificar(not bool(completo_checagem.get("ok", true)),
		"um ramo completo não aceita novo rank")
	_verificar(bool(completo_checagem.get("completo", false)),
		"a checagem sinaliza ramo completo")


func _testar_escala_frequencia() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var dados := Supremo.carregar_dados()
	var evento := Supremo.evento_por_id(dados, "mob_galactico")
	var escala_base := Supremo.escala_evento(heroi, evento, dados)
	var recarga_base := Supremo.recarga_evento(heroi, evento, dados)
	_verificar(is_equal_approx(escala_base, 1.0), "sem rank a escala do evento é 1.0")
	_verificar(recarga_base > 0.0, "o evento tem recarga base")

	_dar_recursos(heroi)
	Supremo.avancar_rank(heroi, "mobs_galacticos", 1000.0, dados)
	var escala_rank := Supremo.escala_evento(heroi, evento, dados)
	var recarga_rank := Supremo.recarga_evento(heroi, evento, dados)
	_verificar(escala_rank > escala_base, "o rank aumenta a escala do evento")
	_verificar(recarga_rank < recarga_base, "o rank reduz a recarga do evento")
	_verificar(recarga_rank >= Supremo.regra(dados, "recarga_minima", 300.0),
		"a recarga nunca fica abaixo do mínimo")


func _testar_eventos() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var dados := Supremo.carregar_dados()

	var bloqueado := Supremo.pode_disparar_evento(heroi, "mob_galactico", 1000.0, dados)
	_verificar(not bool(bloqueado.get("ok", true)),
		"o evento exige o rank mínimo do ramo")

	var arma := Supremo.disparar_evento(heroi, "arma_suprema", 1000.0, dados)
	_verificar(bool(arma.get("ok", false)), "o evento sem rank mínimo dispara")
	var eventos_estado: Dictionary = Supremo.estado(heroi).get("eventos", {})
	_verificar(is_equal_approx(float(eventos_estado.get("arma_suprema", 0.0)), 1000.0),
		"o instante do evento é gravado")
	var historico: Array = Supremo.estado(heroi).get("historico", [])
	_verificar(historico.size() == 1, "o evento entra no histórico")
	_verificar(str((historico[0] as Dictionary).get("evento", "")) == "arma_suprema",
		"o histórico guarda o id do evento")
	var registros := LogSystem.registros_por_categoria(heroi, "supremo")
	_verificar(registros.size() >= 1, "a Sala de Log registra a ação do Supremo")

	var repetido := Supremo.disparar_evento(heroi, "arma_suprema", 1100.0, dados)
	_verificar(not bool(repetido.get("ok", true)), "o evento respeita a recarga")
	_verificar(float(repetido.get("restante", 0.0)) > 0.0,
		"a recarga informa o tempo restante")
	var recarga := Supremo.recarga_evento(heroi, Supremo.evento_por_id(dados, "arma_suprema"), dados)
	var liberado := Supremo.disparar_evento(heroi, "arma_suprema", 1000.0 + recarga + 1.0, dados)
	_verificar(bool(liberado.get("ok", false)), "depois da recarga o evento volta")

	# Depois de evoluir o ramo, o evento correspondente fica disponível.
	_dar_recursos(heroi)
	Supremo.avancar_rank(heroi, "mobs_galacticos", 1000.0, dados)
	var pronto := Supremo.pode_disparar_evento(heroi, "mob_galactico", 5000.0, dados)
	_verificar(bool(pronto.get("ok", false)), "o rank libera o evento do ramo")
	_verificar(float(pronto.get("escala", 0.0)) > 1.0,
		"o evento liberado já carrega a escala do rank")


func _testar_decisao() -> void:
	var heroi := _personagem()
	Supremo.normalizar_personagem(heroi)
	var dados := Supremo.carregar_dados()

	var primeira := Supremo.tomar_decisao(heroi, 1000.0, dados)
	_verificar(not bool(primeira.get("ok", true)), "a primeira decisão só observa")
	var segunda := Supremo.tomar_decisao(heroi, 1100.0, dados)
	_verificar(not bool(segunda.get("ok", true)),
		"a decisão respeita o intervalo configurado")

	# Sem recursos, o Supremo dispara o primeiro evento pronto (arma suprema).
	var terceira := Supremo.tomar_decisao(heroi, 1400.0, dados)
	_verificar(bool(terceira.get("ok", false)),
		"sem recursos o Supremo dispara um evento pronto")
	_verificar(str(terceira.get("evento", "")) == "arma_suprema",
		"o primeiro evento pronto é a arma suprema")

	# Com a arma em recarga e sem ranks, a próxima decisão não tem o que fazer.
	var quarta := Supremo.tomar_decisao(heroi, 1800.0, dados)
	_verificar(not bool(quarta.get("ok", true)),
		"sem recursos e sem eventos prontos o Supremo aguarda")

	# Com recursos, a decisão evolui a árvore.
	var rico := _personagem()
	_dar_recursos(rico)
	Supremo.tomar_decisao(rico, 1000.0, dados)
	var evolucao := Supremo.tomar_decisao(rico, 1400.0, dados)
	_verificar(bool(evolucao.get("ok", false)), "com recursos a decisão evolui a árvore")
	_verificar(Supremo.total_ranks(rico) > 0, "a decisão autônoma sobe um rank")


func _testar_textos() -> void:
	var heroi := _personagem()
	_dar_recursos(heroi)
	var dados := Supremo.carregar_dados()
	var status := Supremo.texto_status(heroi, dados)
	_verificar(status.contains("Supremo"), "o status nomeia o Supremo")
	_verificar(status.contains("Glória"), "o status mostra a Glória")
	_verificar(status.contains("Cosmos"), "o status mostra os cosmos")
	_verificar(status.contains("Poeira"), "o status mostra a poeira estelar")

	var hud := Supremo.texto_hud(heroi, dados)
	_verificar(hud.contains("Supremo"), "o HUD mostra o Supremo")
	_verificar(hud.contains("ranks"), "o HUD mostra os ranks")

	var perfil := Supremo.texto_perfil(dados)
	_verificar(perfil.contains("Fúria"), "o perfil mostra a Fúria")
	_verificar(perfil.contains("Bênção"), "o perfil mostra a Bênção")
	_verificar(perfil.contains("humanos"), "o perfil mostra a raça do servidor")

	var arvore := Supremo.texto_arvore(heroi, dados)
	_verificar(arvore.contains("Árvore interna"), "o texto descreve a árvore interna")
	_verificar(arvore.contains("Forja Suprema"), "o texto lista os ramos")
	_verificar(arvore.contains("não controla"), "o texto deixa claro que o jogador não controla")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	_dar_recursos(heroi)
	Supremo.avancar_rank(heroi, "forja_suprema", 1000.0)
	Supremo.registrar_coleta(heroi, 7.0, 9.0)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Supremo.normalizar_personagem(salvo)
	_verificar(Supremo.rank_atual(salvo, "forja_suprema") == 1,
		"o save guarda o rank do Supremo")
	_verificar(Supremo.gloria(salvo) > 0.0, "o save guarda a Glória do Supremo")
	_verificar(Supremo.cosmos(salvo) > 0.0, "o save guarda os cosmos")
	_verificar(Supremo.poeira(salvo) > 0.0, "o save guarda a poeira estelar")
	var eventos_salvos: Dictionary = Supremo.estado(salvo).get("eventos", {})
	_verificar(eventos_salvos is Dictionary, "o save guarda o estado dos eventos")
	_limpar_save()


func _testar_mundo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var dados_supremo: Dictionary = cena.get("dados_supremo") as Dictionary
	_verificar(not dados_supremo.is_empty(), "o mundo carrega os dados do Supremo")
	var rotulo: Label = cena.get("rotulo_supremo_info") as Label
	_verificar(rotulo != null, "o painel do reino cria o observatório do Supremo")
	if rotulo != null:
		cena.call("_atualizar_painel_reino")
		_verificar(rotulo.text.contains("Supremo"), "o observatório mostra o Supremo")
		_verificar(rotulo.text.contains("Fúria"), "o observatório mostra o perfil de Fúria")
	var hud: Label = cena.get("rotulo_reino_hud") as Label
	cena.call("_atualizar_hud_reino")
	_verificar(hud != null and hud.text.contains("Supremo"),
		"o HUD do reino mostra o Supremo para o Deus")
	var categoria := LogSystem.nome_categoria(LogSystem.carregar_dados(), "supremo")
	_verificar(categoria == "Supremo", "a Sala de Log tem a categoria Supremo")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
