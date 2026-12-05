# Teste do Marco 25A: árvore dos deuses (Fase 2).
# Cobre os três ramos (servos, forja e mobs globais), custos em Adoração e
# recursos da forja, nível do deus, bônus de farm/forja, armas únicas e
# lendárias, limite de 18 mobs globais, persistência e integração no painel
# do reino e no mundo.
extends SceneTree

const GodTree = preload("res://scripts/god_tree_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Reino = preload("res://scripts/reino_system.gd")
const Ascensao = preload("res://scripts/ascension_system.gd")
const Climate = preload("res://scripts/climate_power_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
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
		"nome": "Aurora", "raca_id": raca_id, "raca": raca_id, "genero": "Feminino",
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
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": raca_id,
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _preparar(heroi: Dictionary, adoracao: float, forja: Dictionary,
		coletores: Array = []) -> void:
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	div["mana"] = 100.0
	div["ultima_atualizacao"] = 1000.0
	var entrada := Divino.estado_planeta(heroi)
	entrada["adoracao"] = adoracao
	entrada["medo"] = 0.0
	entrada["ultimo_clima_desastre"] = 0.0
	entrada["ultimo_clima_bencao"] = 0.0
	heroi["reino"] = {
		"recursos": {"madeira": 0.0, "comida": 0.0, "ouro": 0.0, "mana": 0.0},
		"forja": forja.duplicate(true),
		"coletores": coletores.duplicate(true),
		"npcs_divinos": [],
		"populacao_maxima": 6,
		"total_criados": coletores.size(),
		"ultima_producao": 1000.0,
	}
	GodTree.normalizar_personagem(heroi)


func _forja_cheia() -> Dictionary:
	return {"madeira": 500.0, "ouro": 500.0, "mana": 500.0}


func _run() -> void:
	_testar_dados()
	_testar_normalizacao()
	_testar_compra_servos()
	_testar_compra_forja()
	_testar_custos_insuficientes()
	_testar_mobs_globais()
	_testar_nivel_escala_clima()
	_testar_bonus_reino()
	_testar_persistencia()
	await _testar_mundo()


func _testar_dados() -> void:
	var dados := GodTree.carregar_dados()
	var lista := GodTree.ramos(dados)
	_verificar(lista.size() == 3, "árvore tem três ramos")
	var ids: Dictionary = {}
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var ramo: Dictionary = entrada
		var ramo_id := str(ramo.get("id", ""))
		ids[ramo_id] = true
		_verificar(not ramo_id.is_empty(), "ramo tem id")
		_verificar(not str(ramo.get("nome", "")).is_empty(), "ramo %s tem nome" % ramo_id)
		var ranks := GodTree.ranks_do_ramo(ramo)
		_verificar(ranks.size() == 3, "ramo %s tem três ranks" % ramo_id)
		for r in range(1, 4):
			var info := GodTree.rank_info(ramo, r)
			_verificar(not info.is_empty(), "ramo %s tem o rank %d" % [ramo_id, r])
			_verificar(GodTree.custo_adoracao(info) > 0.0,
				"rank %d de %s custa Adoração" % [r, ramo_id])
			_verificar(not GodTree.custo_forja(info).is_empty(),
				"rank %d de %s custa recursos da forja" % [r, ramo_id])
	_verificar(ids.has("servos") and ids.has("forja") and ids.has("mobs"),
		"ramos são servos, forja e mobs")

	var mobs := GodTree.mobs_globais(dados)
	_verificar(mobs.size() == 9, "nove modelos de mobs globais")
	var racas: Dictionary = {}
	for entrada in mobs:
		if not entrada is Dictionary:
			continue
		var mob: Dictionary = entrada
		var raca := str(mob.get("raca_id", ""))
		racas[raca] = true
		_verificar(float(mob.get("vida", 0.0)) > 0.0, "mob %s tem vida" % str(mob.get("id", "")))
		_verificar(float(mob.get("dano", 0.0)) > 0.0, "mob %s tem dano" % str(mob.get("id", "")))
	_verificar(racas.size() == 9, "cada raça tem um modelo de mob global")

	_verificar(int(GodTree.regra(dados, "nivel_deus_base", 0.0)) == 1,
		"nível do deus começa em 1")
	_verificar(int(GodTree.regra(dados, "mobs_por_raca", 0.0)) == 2,
		"dois mobs por raça ascendida")
	_verificar(int(GodTree.regra(dados, "max_mobs_globais", 0.0)) == 18,
		"limite total de 18 mobs globais")


func _testar_normalizacao() -> void:
	var heroi := _personagem("elfos")
	GodTree.normalizar_personagem(heroi)
	var estado := GodTree.estado(heroi)
	var ranks: Dictionary = estado.get("ranks", {})
	_verificar(int(ranks.get("servos", -1)) == 0, "save novo começa sem ranks de servos")
	_verificar(int(ranks.get("forja", -1)) == 0, "save novo começa sem ranks de forja")
	_verificar(int(ranks.get("mobs", -1)) == 0, "save novo começa sem ranks de mobs")
	_verificar(GodTree.total_ranks(heroi) == 0, "save novo tem zero ranks")
	_verificar(GodTree.nivel_deus(heroi) == 1, "save novo tem Deus nível 1")
	_verificar(Ascensao.nivel_deus(heroi) == 1, "Ascensão também lê o nível 1")
	_verificar(is_zero_approx(GodTree.bonus_farm(heroi)), "sem servos não há bônus de farm")
	_verificar(is_zero_approx(GodTree.bonus_forja(heroi)), "sem servos não há bônus de forja")
	_verificar(GodTree.mobs_criados(heroi) == 0, "save novo não tem mobs globais")
	_verificar(GodTree.capacidade_mobs(heroi) == 0, "save novo não pode criar mobs")


func _testar_compra_servos() -> void:
	var heroi := _personagem("elfos")
	_preparar(heroi, 100.0, _forja_cheia())
	var checagem := GodTree.pode_comprar(heroi, "servos")
	_verificar(bool(checagem.get("ok", false)), "primeiro servo está disponível")

	var resultado := GodTree.comprar_rank(heroi, "servos", 1000.0)
	_verificar(bool(resultado.get("ok", false)), "primeiro servo é comprado")
	_verificar(GodTree.rank_atual(heroi, "servos") == 1, "rank de servos vai para 1")
	_verificar(GodTree.lista_servos(heroi).size() == 1, "um servo divino é criado")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 80.0),
		"primeiro servo custa 20 de Adoração")
	_verificar(is_equal_approx(Reino.forja(heroi).get("ouro", 0.0), 460.0),
		"primeiro servo custa 40 de ouro da forja")
	_verificar(is_equal_approx(Reino.forja(heroi).get("madeira", 0.0), 470.0),
		"primeiro servo custa 30 de madeira da forja")
	_verificar(GodTree.nivel_deus(heroi) == 2, "primeiro rank sobe o Deus para nível 2")
	_verificar(Ascensao.nivel_deus(heroi) == 2, "Ascensão lê o nível 2")
	_verificar(is_equal_approx(GodTree.bonus_farm(heroi), 0.05),
		"servo 1 dá +5% de farm")
	_verificar(is_equal_approx(GodTree.bonus_forja(heroi), 0.10),
		"servo 1 dá +10% de forja")

	# Recarrega a Adoração para comprar os próximos ranks.
	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	GodTree.comprar_rank(heroi, "servos", 1000.0)
	_verificar(GodTree.rank_atual(heroi, "servos") == 2, "rank de servos vai para 2")
	_verificar(GodTree.lista_servos(heroi).size() == 2, "dois servos divinos")
	_verificar(is_equal_approx(GodTree.bonus_farm(heroi), 0.15),
		"dois servos somam +15% de farm")
	_verificar(is_equal_approx(GodTree.bonus_forja(heroi), 0.30),
		"dois servos somam +30% de forja")

	Divino.aplicar_efeito(heroi, 0.0, 55.0, "", Divino.carregar_dados())
	GodTree.comprar_rank(heroi, "servos", 1000.0)
	_verificar(GodTree.rank_atual(heroi, "servos") == 3, "rank de servos vai para 3")
	_verificar(GodTree.lista_servos(heroi).size() == 3, "três servos divinos")
	_verificar(is_equal_approx(GodTree.bonus_farm(heroi), 0.30),
		"três servos somam +30% de farm")
	_verificar(is_equal_approx(GodTree.bonus_forja(heroi), 0.60),
		"três servos somam +60% de forja")
	_verificar(GodTree.nivel_deus(heroi) == 4, "três ranks sobem o Deus para nível 4")

	var completo := GodTree.pode_comprar(heroi, "servos")
	_verificar(not bool(completo.get("ok", true)), "ramo de servos completo não compra")
	_verificar(bool(completo.get("completo", false)), "ramo completo é sinalizado")
	_verificar(str(completo.get("texto", "")).contains("completo"),
		"aviso explica que o ramo está completo")


func _testar_compra_forja() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var heroi := _personagem("elfos")
	_preparar(heroi, 100.0, _forja_cheia())

	var r1 := GodTree.comprar_rank(heroi, "forja", 1000.0, {}, catalogo)
	_verificar(bool(r1.get("ok", false)), "primeira arma divina é forjada")
	_verificar(int(heroi.get("inventario", {}).get("lamina_aurora", 0)) == 1,
		"Lâmina da Aurora entra na mochila")
	var estado_inicial := GodTree.estado(heroi)
	var armas_iniciais: Array = estado_inicial.get("armas_forjadas", [])
	_verificar(armas_iniciais.has("lamina_aurora"), "Lâmina da Aurora fica registrada")
	var lamina := Inventario.buscar_item(catalogo, "lamina_aurora")
	_verificar(str(lamina.get("raridade", "")) == "Único", "Lâmina da Aurora é Única")
	_verificar(Equipamento.eh_equipavel(lamina), "Lâmina da Aurora é equipável")
	_verificar(str(r1.get("texto", "")).contains("Lâmina da Aurora"),
		"texto nomeia a arma forjada")

	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	var r2 := GodTree.comprar_rank(heroi, "forja", 1000.0, {}, catalogo)
	_verificar(bool(r2.get("ok", false)), "arma lendária é forjada")
	_verificar(int(heroi.get("inventario", {}).get("machado_trovao", 0)) == 1,
		"Machado do Trovão entra na mochila")
	_verificar(str(Inventario.buscar_item(catalogo, "machado_trovao").get("raridade", ""))
		== "Lendário", "Machado do Trovão é Lendário")

	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	var r3 := GodTree.comprar_rank(heroi, "forja", 1000.0, {}, catalogo)
	_verificar(bool(r3.get("ok", false)), "segunda arma lendária é forjada")
	_verificar(int(heroi.get("inventario", {}).get("cetro_estelar", 0)) == 1,
		"Cetro Estelar entra na mochila")
	_verificar(str(Inventario.buscar_item(catalogo, "cetro_estelar").get("raridade", ""))
		== "Lendário", "Cetro Estelar é Lendário")
	var estado_forja := GodTree.estado(heroi)
	var armas: Array = estado_forja.get("armas_forjadas", [])
	_verificar(armas.size() == 3, "três armas divinas ficam registradas")
	_verificar(GodTree.nivel_deus(heroi) == 4, "forja também sobe o nível do Deus")


func _testar_custos_insuficientes() -> void:
	var sem_adoracao := _personagem("elfos")
	_preparar(sem_adoracao, 5.0, _forja_cheia())
	var checagem := GodTree.pode_comprar(sem_adoracao, "servos")
	_verificar(not bool(checagem.get("ok", true)), "sem Adoração não compra rank")
	_verificar(str(checagem.get("texto", "")).contains("Adoração insuficiente"),
		"aviso explica a Adoração insuficiente")
	var tentativa := GodTree.comprar_rank(sem_adoracao, "servos", 1000.0)
	_verificar(not bool(tentativa.get("ok", true)), "compra sem Adoração falha")
	_verificar(GodTree.rank_atual(sem_adoracao, "servos") == 0,
		"rank não muda quando a compra falha")

	var sem_forja := _personagem("elfos")
	_preparar(sem_forja, 100.0, {"madeira": 0.0, "ouro": 0.0, "mana": 0.0})
	var checagem_forja := GodTree.pode_comprar(sem_forja, "servos")
	_verificar(not bool(checagem_forja.get("ok", true)), "sem forja não compra rank")
	_verificar(str(checagem_forja.get("texto", "")).contains("Forja insuficiente"),
		"aviso explica a forja insuficiente")
	_verificar(GodTree.rank_atual(sem_forja, "servos") == 0,
		"rank não muda sem recursos da forja")

	var comum := _personagem("elfos", false)
	_preparar(comum, 100.0, _forja_cheia())
	var sem_deus := GodTree.pode_comprar(comum, "servos")
	_verificar(not bool(sem_deus.get("ok", true)), "não-Deus não evolui a árvore")
	_verificar(str(sem_deus.get("texto", "")).contains("Deus"),
		"aviso explica que só um Deus evolui a árvore")


func _testar_mobs_globais() -> void:
	var heroi := _personagem("elfos")
	_preparar(heroi, 100.0, _forja_cheia())
	_verificar(not bool(GodTree.pode_criar_mob(heroi).get("ok", true)),
		"sem rank de mobs não cria mob global")

	GodTree.comprar_rank(heroi, "mobs", 1000.0)
	_verificar(GodTree.racas_desbloqueadas(heroi) == 3, "rank 1 libera 3 raças")
	_verificar(GodTree.capacidade_mobs(heroi) == 6, "rank 1 permite 6 mobs globais")
	var templates := GodTree.templates_disponiveis(heroi)
	_verificar(templates.size() == 3, "rank 1 oferece 3 modelos")
	_verificar(str((templates[0] as Dictionary).get("raca_id", "")) == "elfos",
		"o modelo da própria raça vem primeiro")

	for i in 6:
		var criado := GodTree.criar_mob_global(heroi, {}, [float(i), float(i) * 2.0])
		_verificar(bool(criado.get("ok", false)), "mob global %d é criado" % (i + 1))
	_verificar(GodTree.mobs_criados(heroi) == 6, "seis mobs globais criados")
	var lista := GodTree.lista_mobs_globais(heroi)
	var primeira: Dictionary = lista[0]
	_verificar(is_equal_approx(float(primeira.get("x", 0.0)), 0.0),
		"posição x do mob é guardada")
	_verificar(is_equal_approx(float(primeira.get("z", 0.0)), 0.0),
		"posição z do mob é guardada")
	var excedente := GodTree.criar_mob_global(heroi, {}, [0.0, 0.0])
	_verificar(not bool(excedente.get("ok", true)), "sétimo mob é bloqueado")
	_verificar(str(excedente.get("texto", "")).contains("Limite"),
		"aviso explica o limite de mobs")

	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	GodTree.comprar_rank(heroi, "mobs", 1000.0)
	_verificar(GodTree.capacidade_mobs(heroi) == 12, "rank 2 permite 12 mobs globais")
	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	GodTree.comprar_rank(heroi, "mobs", 1000.0)
	_verificar(GodTree.capacidade_mobs(heroi) == 18, "rank 3 permite 18 mobs globais")
	_verificar(GodTree.racas_desbloqueadas(heroi) == 9, "rank 3 libera as 9 raças")
	_verificar(GodTree.templates_disponiveis(heroi).size() == 9,
		"rank 3 oferece os 9 modelos")

	for i in range(6, 18):
		GodTree.criar_mob_global(heroi, {}, [float(i), 0.0])
	_verificar(GodTree.mobs_criados(heroi) == 18, "o mundo chega a 18 mobs globais")
	var decimo_nono := GodTree.criar_mob_global(heroi, {}, [0.0, 0.0])
	_verificar(not bool(decimo_nono.get("ok", true)),
		"o 19º mob global é bloqueado")


func _testar_nivel_escala_clima() -> void:
	var heroi := _personagem("elfos")
	_preparar(heroi, 100.0, _forja_cheia())
	_verificar(Climate.dano(heroi) == 1, "Deus nível 1 tem dano climático 1")
	_verificar(is_equal_approx(Climate.largura(heroi), 16.0),
		"Deus nível 1 tem largura climática 16 m")

	heroi["arvore_deuses"] = {"ranks": {"servos": 2}}
	GodTree.normalizar_personagem(heroi)
	_verificar(GodTree.nivel_deus(heroi) == 3, "dois ranks sobem o Deus para nível 3")
	_verificar(Climate.dano(heroi) == 2, "Deus nível 3 tem dano climático 2")
	_verificar(is_equal_approx(Climate.largura(heroi), 20.0),
		"Deus nível 3 tem largura climática 20 m")

	heroi["arvore_deuses"] = {"ranks": {"servos": 3, "forja": 3, "mobs": 3}}
	GodTree.normalizar_personagem(heroi)
	_verificar(GodTree.total_ranks(heroi) == 9, "nove ranks no total")
	_verificar(GodTree.nivel_deus(heroi) == 10, "árvore completa leva ao Deus nível 10")
	_verificar(Ascensao.nivel_deus(heroi) == 10, "Ascensão lê o nível 10")
	_verificar(Climate.dano(heroi) == 6, "Deus nível 10 tem dano climático 6")
	_verificar(is_equal_approx(Climate.largura(heroi), 34.0),
		"Deus nível 10 tem largura climática 34 m")


func _testar_bonus_reino() -> void:
	var coletor := {
		"id": "garimpeiro_1", "tipo": "garimpeiro", "nivel": 1, "criado_em": 0,
	}
	var sem_servos := _personagem("elfos")
	_preparar(sem_servos, 100.0, _forja_cheia(), [coletor])
	_verificar(is_equal_approx(Reino.bonus_farm(sem_servos), 0.02),
		"um coletor dá +2% de farm")

	var com_servos := _personagem("elfos")
	_preparar(com_servos, 100.0, _forja_cheia(), [coletor])
	GodTree.comprar_rank(com_servos, "servos", 1000.0)
	_verificar(is_equal_approx(Reino.bonus_farm(com_servos), 0.07),
		"coletor + servo dão +7% de farm")
	_verificar(is_equal_approx(Reino.bonus_forja_divina(com_servos), 0.10),
		"servo dá +10% de bônus de forja")

	# O servo desvia mais produção para a forja. Iguala o estoque dos dois
	# heróis antes de produzir para comparar só a fração desviada.
	var reino_com := Reino.reino(com_servos)
	var forja_com_dict: Dictionary = reino_com.get("forja", {})
	forja_com_dict["ouro"] = 500.0
	forja_com_dict["madeira"] = 500.0
	forja_com_dict["mana"] = 500.0
	reino_com["forja"] = forja_com_dict
	com_servos["reino"] = reino_com

	Reino.produzir(sem_servos, 1060.0)
	Reino.produzir(com_servos, 1060.0)
	var ganho_sem := float(Reino.forja(sem_servos).get("ouro", 0.0)) - 500.0
	var ganho_com := float(Reino.forja(com_servos).get("ouro", 0.0)) - 500.0
	_verificar(ganho_com > ganho_sem,
		"servo divino aumenta o ouro que chega à forja")
	_verificar(is_equal_approx(ganho_sem, 0.75), "sem servo, 25% do ouro vai à forja")
	_verificar(is_equal_approx(ganho_com, 0.825), "com servo, 27,5% do ouro vai à forja")


func _testar_persistencia() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var heroi := _personagem("elfos")
	_preparar(heroi, 100.0, _forja_cheia())
	GodTree.comprar_rank(heroi, "servos", 1000.0)
	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	GodTree.comprar_rank(heroi, "forja", 1000.0, {}, catalogo)
	Divino.aplicar_efeito(heroi, 0.0, 20.0, "", Divino.carregar_dados())
	GodTree.comprar_rank(heroi, "mobs", 1000.0)
	GodTree.criar_mob_global(heroi, {}, [7.0, -3.0])
	var nivel_antes := GodTree.nivel_deus(heroi)

	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	GodTree.normalizar_personagem(salvo)
	_verificar(GodTree.rank_atual(salvo, "servos") == 1, "save guarda o rank de servos")
	_verificar(GodTree.rank_atual(salvo, "forja") == 1, "save guarda o rank de forja")
	_verificar(GodTree.rank_atual(salvo, "mobs") == 1, "save guarda o rank de mobs")
	_verificar(GodTree.nivel_deus(salvo) == nivel_antes, "save guarda o nível do Deus")
	_verificar(GodTree.lista_servos(salvo).size() == 1, "save guarda o servo divino")
	_verificar(GodTree.mobs_criados(salvo) == 1, "save guarda o mob global")
	_verificar(int(salvo.get("inventario", {}).get("lamina_aurora", 0)) == 1,
		"save guarda a arma forjada")
	var mob_salvo: Dictionary = GodTree.lista_mobs_globais(salvo)[0]
	_verificar(is_equal_approx(float(mob_salvo.get("x", 0.0)), 7.0),
		"save guarda a posição x do mob")
	_verificar(is_equal_approx(float(mob_salvo.get("z", 0.0)), -3.0),
		"save guarda a posição z do mob")


func _testar_mundo() -> void:
	var heroi := _personagem("elfos")
	_preparar(heroi, 100.0, _forja_cheia())
	SaveSystem.salvar(heroi)

	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(bool(cena.get("_reino_aberto")), "G abre o painel do reino")
	_verificar(cena.rotulo_arvore_info != null, "painel tem o texto da árvore")
	_verificar(str(cena.rotulo_arvore_info.text).contains("Árvore dos deuses"),
		"painel mostra a árvore dos deuses")
	_verificar(str(cena.rotulo_arvore_info.text).contains("Deus nível 1"),
		"painel mostra o nível do Deus")
	_verificar(cena.botoes_arvore.size() == 3, "painel tem os três ramos")
	_verificar(cena.botoes_arvore.has("servos") and cena.botoes_arvore.has("forja")
		and cena.botoes_arvore.has("mobs"), "painel tem servos, forja e mobs")
	_verificar(str(cena.botoes_arvore["servos"].text).contains("Servos Divinos"),
		"botão de servos mostra o ramo")
	_verificar(str(cena.botoes_arvore["forja"].text).contains("Lâmina da Aurora"),
		"botão de forja mostra a próxima arma")
	_verificar(cena.botao_mob_global != null, "painel tem o botão de mob global")
	_verificar(cena.botao_mob_global.disabled, "mob global começa bloqueado")

	cena.call("_ao_comprar_rank", "servos")
	await process_frame
	_verificar(GodTree.rank_atual(cena.personagem, "servos") == 1,
		"painel compra o primeiro servo")
	_verificar(cena.servos_mundo.size() == 1, "o servo aparece no mundo")
	_verificar(GodTree.nivel_deus(cena.personagem) == 2,
		"o nível do Deus sobe no mundo")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("Servo"),
		"painel avisa o servo criado")
	_verificar(_ultimo_log_contem(cena.personagem, "Servo"),
		"a compra é registrada na Sala de Log")

	cena.call("_ao_comprar_rank", "mobs")
	await process_frame
	_verificar(GodTree.rank_atual(cena.personagem, "mobs") == 1,
		"painel compra o rank de mobs")
	_verificar(not cena.botao_mob_global.disabled, "mob global fica disponível")
	_verificar(str(cena.botao_mob_global.text).contains("0/6"),
		"botão de mob mostra a capacidade")

	var mobs_antes: int = cena.mobs_no_mundo.size()
	cena.call("_ao_criar_mob_global")
	await process_frame
	_verificar(GodTree.mobs_criados(cena.personagem) == 1,
		"painel cria um mob global")
	_verificar(cena.mobs_globais_mundo.size() == 1, "o mob global aparece no mundo")
	_verificar(cena.mobs_no_mundo.size() == mobs_antes + 1,
		"o mob global entra na lista de combate")
	_verificar(str(cena.botao_mob_global.text).contains("1/6"),
		"botão de mob atualiza o contador")

	var salvo := SaveSystem.carregar()
	GodTree.normalizar_personagem(salvo)
	_verificar(GodTree.rank_atual(salvo, "servos") == 1, "o servo é salvo pelo painel")
	_verificar(GodTree.mobs_criados(salvo) == 1, "o mob global é salvo pelo painel")

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(not bool(cena.get("_reino_aberto")), "G fecha o painel do reino")

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))


func _ultimo_log_contem(personagem: Dictionary, texto: String) -> bool:
	var bruto: Variant = personagem.get("log", [])
	if not bruto is Array:
		return false
	var lista: Array = bruto
	if lista.is_empty():
		return false
	var ultimo: Variant = lista[lista.size() - 1]
	if not ultimo is Dictionary:
		return false
	return str((ultimo as Dictionary).get("texto", "")).contains(texto)


func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento
