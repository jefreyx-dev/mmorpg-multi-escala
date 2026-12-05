# Teste do Marco 24: mana divina, Adoração e Medo (Fase 2).
# Cobre os dados, a normalização, a mana compartilhada, a regeneração, os
# medidores por planeta, o bônus de medo na produção do reino, o desastre e a
# bênção básicos, a persistência e a integração no painel do reino.
extends SceneTree

const Divino = preload("res://scripts/divine_system.gd")
const Reino = preload("res://scripts/reino_system.gd")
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
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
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
	_testar_mana_maxima_e_medo()
	_testar_regeneracao()
	_testar_desastre_e_bencao()
	_testar_por_planeta()
	_testar_reino_com_medo()
	_testar_persistencia()
	await _testar_mundo_deus()
	await _testar_mundo_sem_deus()


func _testar_dados() -> void:
	var dados := Divino.carregar_dados()
	_verificar(not dados.is_empty(), "dados divinos carregam")
	_verificar(is_equal_approx(Divino.regra(dados, "adoracao_inicial", 0.0), 50.0),
		"Adoração inicial é 50")
	_verificar(is_equal_approx(Divino.regra(dados, "mana_inicial", 0.0), 40.0),
		"mana inicial é 40")
	_verificar(is_equal_approx(Divino.regra(dados, "medo_maximo", 0.0), 100.0),
		"medo máximo é 100")
	_verificar(is_equal_approx(Divino.regra(dados, "mana_base_maxima", 0.0), 100.0),
		"mana máxima base é 100")
	_verificar(is_equal_approx(Divino.regra(dados, "mana_por_coletor", 0.0), 20.0),
		"cada coletor dá 20 de mana máxima")
	_verificar(is_equal_approx(Divino.regra(dados, "medo_bonus_producao_maximo", 0.0), 0.5),
		"medo dá até +50% de produção")
	_verificar(is_equal_approx(Divino.regra(dados, "medo_penalidade_mana", 0.0), 0.5),
		"medo reduz até 50% da mana")
	_verificar(is_equal_approx(Divino.regra(dados, "desastre_medo", 0.0), 25.0),
		"desastre gera 25 de medo")
	_verificar(is_equal_approx(Divino.regra(dados, "bencao_medo", 0.0), 25.0),
		"bênção remove 25 de medo")


func _testar_normalizacao() -> void:
	var vazio := {}
	Divino.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Divino.normalizar_personagem(heroi)
	_verificar(heroi.get("divino") is Dictionary, "normalização cria o estado divino")
	_verificar(is_equal_approx(Divino.mana(heroi), 40.0), "mana começa em 40")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 50.0), "Adoração começa em 50")
	_verificar(is_equal_approx(Divino.medo(heroi), 0.0), "medo começa em 0")
	_verificar(Divino.planetas(heroi).has("planeta_vale"), "estado fica no planeta atual")
	_verificar(is_equal_approx(Divino.mana_maxima(heroi), 100.0),
		"sem coletores, mana máxima é 100")

	var div := Divino.divino(heroi)
	div["mana"] = 70.0
	Divino.normalizar_personagem(heroi)
	_verificar(is_equal_approx(Divino.mana(heroi), 70.0),
		"normalizar de novo não reseta a mana")

	var entrada := Divino.estado_planeta(heroi)
	entrada["adoracao"] = 80.0
	entrada["medo"] = 20.0
	Divino.normalizar_personagem(heroi)
	_verificar(is_equal_approx(Divino.adoracao(heroi), 80.0),
		"normalizar de novo não reseta a Adoração")
	_verificar(is_equal_approx(Divino.medo(heroi), 20.0),
		"normalizar de novo não reseta o medo")

	# Valores corrompidos são corrigidos.
	entrada["adoracao"] = -5.0
	entrada["medo"] = 999.0
	div["mana"] = 9999.0
	Divino.normalizar_personagem(heroi)
	_verificar(is_equal_approx(Divino.adoracao(heroi), 0.0), "Adoração negativa vira 0")
	_verificar(is_equal_approx(Divino.medo(heroi), 100.0), "medo acima do máximo é cortado")
	_verificar(is_equal_approx(Divino.mana(heroi), 100.0), "mana acima do máximo é cortada")

	# Planeta novo ganha o próprio estado, sem tocar no anterior.
	heroi["planeta"] = {"id": "planeta_x", "nome": "Planeta X"}
	Divino.normalizar_personagem(heroi)
	_verificar(Divino.planetas(heroi).has("planeta_x"), "planeta novo ganha estado próprio")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 50.0),
		"planeta novo começa com Adoração 50")


func _testar_mana_maxima_e_medo() -> void:
	var heroi := _personagem()
	heroi["reino"] = {
		"coletores": [
			{"id": "lenhador_1", "tipo": "lenhador", "nivel": 1, "criado_em": 0},
			{"id": "fazendeiro_1", "tipo": "fazendeiro", "nivel": 1, "criado_em": 0},
			{"id": "garimpeiro_1", "tipo": "garimpeiro", "nivel": 1, "criado_em": 0},
			{"id": "canalizador_1", "tipo": "canalizador", "nivel": 1, "criado_em": 0},
		],
	}
	Divino.normalizar_personagem(heroi)
	_verificar(is_equal_approx(Divino.mana_maxima(heroi), 180.0),
		"4 coletores dão 180 de mana máxima")

	var entrada := Divino.estado_planeta(heroi)
	entrada["medo"] = 0.0
	_verificar(is_equal_approx(Divino.bonus_producao(heroi), 0.0),
		"sem medo não há bônus de produção")
	_verificar(is_equal_approx(Divino.penalidade_mana(heroi), 0.0),
		"sem medo não há penalidade de mana")

	entrada["medo"] = 50.0
	_verificar(is_equal_approx(Divino.bonus_producao(heroi), 0.25),
		"medo 50 dá +25% de produção")
	_verificar(is_equal_approx(Divino.penalidade_mana(heroi), 0.25),
		"medo 50 reduz 25% da mana")

	entrada["medo"] = 100.0
	_verificar(is_equal_approx(Divino.bonus_producao(heroi), 0.5),
		"medo 100 dá +50% de produção")
	_verificar(is_equal_approx(Divino.penalidade_mana(heroi), 0.5),
		"medo 100 reduz 50% da mana")

	_verificar(is_equal_approx(Divino.adoracao_por_minuto(heroi), -1.0),
		"medo 100 com 4 coletores reduz a Adoração em 1/min")

	var sem_coletores := _personagem()
	Divino.normalizar_personagem(sem_coletores)
	_verificar(is_equal_approx(Divino.adoracao_por_minuto(sem_coletores), 2.0),
		"sem coletores e sem medo, Adoração sobe 2/min")
	var entrada_sem := Divino.estado_planeta(sem_coletores)
	entrada_sem["medo"] = 100.0
	_verificar(is_equal_approx(Divino.adoracao_por_minuto(sem_coletores), -3.0),
		"medo 100 sem coletores reduz a Adoração em 3/min")


func _testar_regeneracao() -> void:
	var heroi := _personagem()
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	var entrada := Divino.estado_planeta(heroi)
	div["mana"] = 40.0
	div["ultima_atualizacao"] = 1000.0
	entrada["adoracao"] = 50.0
	entrada["medo"] = 0.0

	var resultado := Divino.atualizar(heroi, 1060.0)
	_verificar(bool(resultado.get("ok", false)), "atualizar 60 s funciona")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 52.0),
		"Adoração sobe 2 em 60 s sem medo")
	_verificar(is_equal_approx(Divino.mana(heroi), 65.0),
		"mana sobe 25 em 60 s com Adoração 50")

	# Com medo 100 a Adoração cai e a mana recebida é menor.
	div["mana"] = 0.0
	div["ultima_atualizacao"] = 2000.0
	entrada["adoracao"] = 50.0
	entrada["medo"] = 100.0
	Divino.atualizar(heroi, 2060.0)
	_verificar(is_equal_approx(Divino.adoracao(heroi), 47.0),
		"medo 100 reduz a Adoração em 3 em 60 s")
	_verificar(is_equal_approx(Divino.mana(heroi), 12.5),
		"medo 100 reduz a mana recebida pela metade")

	# O tempo offline é limitado.
	div["mana"] = 0.0
	div["ultima_atualizacao"] = 1000.0
	entrada["adoracao"] = 0.0
	entrada["medo"] = 0.0
	var offline := Divino.atualizar(heroi, 999999.0)
	_verificar(not bool(offline.get("ok", true)) or float(offline.get("segundos", 0.0)) <= 28800.0,
		"regeneração offline respeita o limite de tempo")


func _testar_desastre_e_bencao() -> void:
	var heroi := _personagem()
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	var entrada := Divino.estado_planeta(heroi)
	var agora := 5000.0
	div["mana"] = 100.0
	div["ultima_atualizacao"] = agora
	entrada["adoracao"] = 50.0
	entrada["medo"] = 0.0
	entrada["ultimo_desastre"] = 0.0
	entrada["ultima_bencao"] = 0.0

	var desastre := Divino.registrar_desastre(heroi, agora)
	_verificar(bool(desastre.get("ok", false)), "desastre é lançado")
	_verificar(is_equal_approx(Divino.medo(heroi), 25.0), "desastre gera 25 de medo")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 40.0),
		"desastre reduz 10 de Adoração")
	_verificar(is_equal_approx(Divino.mana(heroi), 70.0), "desastre custa 30 de mana")

	var repetido := Divino.registrar_desastre(heroi, agora + 1.0)
	_verificar(not bool(repetido.get("ok", true)), "desastre entra em recarga")
	_verificar(str(repetido.get("texto", "")).contains("recarga"),
		"recarga do desastre é explicada")

	# A bênção tem recarga própria e é a única forma de baixar o medo.
	div["ultima_atualizacao"] = agora + 1.0
	var bencao := Divino.registrar_bencao(heroi, agora + 1.0)
	_verificar(bool(bencao.get("ok", false)), "bênção é concedida")
	_verificar(is_equal_approx(Divino.medo(heroi), 0.0), "bênção remove 25 de medo")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 45.0),
		"bênção devolve 5 de Adoração")
	_verificar(is_equal_approx(Divino.mana(heroi), 50.0), "bênção custa 20 de mana")

	div["ultima_atualizacao"] = agora + 2.0
	var repetida := Divino.registrar_bencao(heroi, agora + 2.0)
	_verificar(not bool(repetida.get("ok", true)), "bênção entra em recarga")

	# O tempo sozinho não reduz o medo.
	entrada["medo"] = 50.0
	div["ultima_atualizacao"] = 6000.0
	Divino.atualizar(heroi, 7000.0)
	_verificar(is_equal_approx(Divino.medo(heroi), 50.0),
		"medo só diminui com bênção, não com o tempo")

	# Sem mana, o poder não é lançado.
	div["mana"] = 0.0
	entrada["ultimo_desastre"] = 0.0
	var sem_mana := Divino.registrar_desastre(heroi, 8000.0)
	_verificar(not bool(sem_mana.get("ok", true)), "desastre sem mana falha")
	_verificar(str(sem_mana.get("texto", "")).contains("Mana insuficiente"),
		"falta de mana é explicada")

	# Recarga expirada libera o poder de novo.
	div["mana"] = 100.0
	entrada["ultimo_desastre"] = 8000.0
	entrada["medo"] = 0.0
	var liberado := Divino.registrar_desastre(heroi, 8060.0)
	_verificar(bool(liberado.get("ok", false)), "desastre libera após 60 s")


func _testar_por_planeta() -> void:
	var heroi := _personagem()
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	var planetas := Divino.planetas(heroi)
	planetas["planeta_b"] = {
		"adoracao": 30.0, "medo": 0.0,
		"ultimo_desastre": 0.0, "ultima_bencao": 0.0,
	}
	div["mana"] = 100.0
	div["ultima_atualizacao"] = 9000.0
	var entrada_a := Divino.estado_planeta(heroi, "planeta_vale")
	entrada_a["adoracao"] = 50.0
	entrada_a["medo"] = 0.0
	entrada_a["ultimo_desastre"] = 0.0

	var desastre := Divino.registrar_desastre(heroi, 9000.0)
	_verificar(bool(desastre.get("ok", false)), "desastre no planeta atual funciona")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_vale"), 25.0),
		"medo sobe no planeta do desastre")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_b"), 0.0),
		"outro planeta não recebe o medo")
	_verificar(is_equal_approx(Divino.mana(heroi), 70.0),
		"a mana é compartilhada entre os planetas")

	# A Adoração do planeta B continua rendendo mana mesmo com medo em A.
	var por_minuto := Divino.mana_por_minuto(heroi)
	_verificar(por_minuto > 30.0 and por_minuto < 35.0,
		"mana por minuto soma a Adoração dos dois planetas com a penalidade de A")


func _testar_reino_com_medo() -> void:
	var sem_medo := _personagem()
	Reino.normalizar_personagem(sem_medo)
	var reino_sem := Reino.reino(sem_medo)
	reino_sem["coletores"] = [
		{"id": "lenhador_1", "tipo": "lenhador", "nivel": 1, "criado_em": 0},
		{"id": "fazendeiro_1", "tipo": "fazendeiro", "nivel": 1, "criado_em": 0},
		{"id": "garimpeiro_1", "tipo": "garimpeiro", "nivel": 1, "criado_em": 0},
		{"id": "canalizador_1", "tipo": "canalizador", "nivel": 1, "criado_em": 0},
	]
	reino_sem["ultima_producao"] = 1000.0
	Divino.normalizar_personagem(sem_medo)

	var com_medo := _personagem()
	Reino.normalizar_personagem(com_medo)
	var reino_com := Reino.reino(com_medo)
	reino_com["coletores"] = reino_sem["coletores"].duplicate(true)
	reino_com["ultima_producao"] = 1000.0
	Divino.normalizar_personagem(com_medo)
	var entrada := Divino.estado_planeta(com_medo)
	entrada["medo"] = 100.0

	var producao_sem := Reino.producao_por_minuto(sem_medo, {}, 0.0)
	var producao_com := Reino.producao_por_minuto(com_medo, {}, 0.5)
	_verificar(is_equal_approx(float(producao_sem.get("madeira", 0.0)), 6.0),
		"sem medo o lenhador produz 6 madeira/min")
	_verificar(is_equal_approx(float(producao_com.get("madeira", 0.0)), 9.0),
		"medo 100 dá +50% de madeira")
	_verificar(is_equal_approx(float(producao_com.get("comida", 0.0)), 7.5),
		"medo 100 dá +50% de comida")
	_verificar(is_equal_approx(float(producao_com.get("ouro", 0.0)), 4.5),
		"medo 100 dá +50% de ouro")
	_verificar(is_equal_approx(float(producao_com.get("mana", 0.0)), 2.0),
		"o medo não aumenta a mana do reino")

	Reino.produzir(sem_medo, 1060.0, {}, 0.0)
	Reino.produzir(com_medo, 1060.0, {}, 0.5)
	var madeira_sem := float(Reino.recursos_atuais(sem_medo).get("madeira", 0.0)) - 30.0
	var madeira_com := float(Reino.recursos_atuais(com_medo).get("madeira", 0.0)) - 30.0
	_verificar(is_equal_approx(madeira_sem, 4.5), "sem medo, 75% de 6 ficam no reino")
	_verificar(is_equal_approx(madeira_com, 6.75), "com medo, 75% de 9 ficam no reino")
	_verificar(is_equal_approx(float(Reino.forja(com_medo).get("madeira", 0.0)), 2.25),
		"o bônus de medo entra antes da divisão da forja")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	var entrada := Divino.estado_planeta(heroi)
	div["mana"] = 77.0
	entrada["adoracao"] = 66.0
	entrada["medo"] = 33.0
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Divino.normalizar_personagem(salvo)
	_verificar(is_equal_approx(Divino.mana(salvo), 77.0), "save guarda a mana")
	_verificar(is_equal_approx(Divino.adoracao(salvo), 66.0), "save guarda a Adoração")
	_verificar(is_equal_approx(Divino.medo(salvo), 33.0), "save guarda o medo")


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
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	var entrada := Divino.estado_planeta(heroi)
	div["mana"] = 150.0
	div["ultima_atualizacao"] = agora
	entrada["adoracao"] = 50.0
	entrada["medo"] = 0.0
	entrada["ultimo_desastre"] = 0.0
	entrada["ultima_bencao"] = 0.0
	SaveSystem.salvar(heroi)

	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(str(cena.rotulo_reino_hud.text).contains("Adoração"),
		"HUD do Deus mostra a Adoração")
	_verificar(str(cena.rotulo_reino_hud.text).contains("Medo"),
		"HUD do Deus mostra o medo")
	_verificar(str(cena.rotulo_reino_hud.text).contains("Mana"),
		"HUD do Deus mostra a mana")

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(bool(cena.get("_reino_aberto")), "G abre o painel do reino")
	_verificar(cena.rotulo_divino_info != null, "painel do reino tem medidores divinos")
	_verificar(str(cena.rotulo_divino_info.text).contains("Adoração"),
		"painel mostra a Adoração")
	_verificar(str(cena.rotulo_divino_info.text).contains("Efeito do medo"),
		"painel explica o efeito do medo")
	_verificar(cena.botao_desastre != null and cena.botao_bencao != null,
		"painel tem os botões de desastre e bênção")
	_verificar(not cena.botao_desastre.disabled, "desastre começa disponível")
	_verificar(not cena.botao_bencao.disabled, "bênção começa disponível")

	var mana_antes := Divino.mana(cena.personagem)
	var adoracao_antes := Divino.adoracao(cena.personagem)
	cena.call("_ao_desastre")
	await process_frame
	_verificar(is_equal_approx(Divino.medo(cena.personagem), 25.0),
		"botão de desastre gera 25 de medo")
	_verificar(Divino.mana(cena.personagem) < mana_antes,
		"desastre gasta mana")
	_verificar(Divino.adoracao(cena.personagem) < adoracao_antes,
		"desastre reduz a Adoração")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("Desastre"),
		"painel avisa o desastre")
	_verificar(str(cena.rotulo_reino_hud.text).contains("Medo 25"),
		"HUD atualiza o medo")
	var salvo := SaveSystem.carregar()
	Divino.normalizar_personagem(salvo)
	_verificar(is_equal_approx(Divino.medo(salvo), 25.0), "desastre é salvo")

	cena.call("_ao_bencao")
	await process_frame
	_verificar(is_equal_approx(Divino.medo(cena.personagem), 0.0),
		"botão de bênção remove o medo")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("Bênção"),
		"painel avisa a bênção")

	cena.call("_ao_desastre")
	await process_frame
	_verificar(is_equal_approx(Divino.medo(cena.personagem), 0.0),
		"desastre em recarga não muda o medo")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("recarga"),
		"painel explica a recarga do desastre")

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(not bool(cena.get("_reino_aberto")), "G fecha o painel do reino")

	cena.queue_free()
	await process_frame


func _testar_mundo_sem_deus() -> void:
	var comum := _personagem("humanos", false)
	SaveSystem.salvar(comum)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(str(cena.rotulo_reino_hud.text).is_empty(),
		"HUD divino fica vazio para não-Deus")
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
