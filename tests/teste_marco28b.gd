# Teste do Marco 28B (Fase 3): Desafios dos Deuses, provas semanais,
# ranking divino, templos/relíquias disputáveis, coleta de cosmos/poeira e
# o encontro de resistência com o Supremo no núcleo.
# Cobre dados, normalização, provas, ranking, coleta, templos, relíquias,
# disputa/defesa, configuração e resultado do núcleo, combate invencível,
# textos, persistência e integração no painel do reino.
extends SceneTree

const Desafios = preload("res://scripts/desafio_system.gd")
const Furia = preload("res://scripts/furia_system.gd")
const Supremo = preload("res://scripts/supremo_system.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Nave = preload("res://scripts/ship_system.gd")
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
		"ouro": 5000, "gloria": 200, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
		"reino": {"populacao": 10},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": "elfos",
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_normalizacao()
	_testar_provas()
	_testar_ranking()
	_testar_coleta()
	_testar_templos()
	_testar_nucleo()
	_testar_combate()
	_testar_textos()
	_testar_persistencia()
	await _testar_mundo()
	await _testar_mapa_galactico()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Desafios.carregar_dados()
	_verificar(not dados.is_empty(), "os dados dos desafios carregam")
	_verificar(Desafios.provas(dados).size() >= 6, "há pelo menos seis provas divinas")
	_verificar(Desafios.templos(dados).size() >= 3, "há templos definidos")
	_verificar(Desafios.regra(dados, "temporada_dias", 0.0) > 0.0, "a temporada tem duração")
	var ids: Dictionary = {}
	for entrada in Desafios.provas(dados):
		if not entrada is Dictionary:
			continue
		var prova: Dictionary = entrada
		var pid := str(prova.get("id", ""))
		ids[pid] = true
		_verificar(not str(prova.get("nome", "")).is_empty(), "a prova %s tem nome" % pid)
		_verificar(int(prova.get("meta", 0)) > 0, "a prova %s tem meta" % pid)
		_verificar(not (prova.get("recompensa", {}) as Dictionary).is_empty(),
			"a prova %s tem recompensa" % pid)
	for esperado in ["prova_abate", "prova_tributo", "prova_coleta", "prova_adoracao", "prova_cometa", "prova_nucleo"]:
		_verificar(ids.has(esperado), "existe a %s" % esperado)


func _testar_normalizacao() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	var estado := Desafios.estado(heroi)
	_verificar(estado.has("provas"), "save novo cria o progresso das provas")
	_verificar(estado.has("templos"), "save novo cria o estado dos templos")
	_verificar(estado.has("nucleo"), "save novo cria o estado do núcleo")
	_verificar((estado.get("concluidas", []) as Array).is_empty(), "save novo começa sem provas concluídas")
	_verificar(Desafios.concluidas_na_semana(heroi) == 0, "save novo começa sem conclusões")


func _testar_provas() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	var gloria_antes := Gloria.gloria(heroi)
	var progresso := Desafios.registrar_progresso(heroi, "morte", 5.0, 1000.0, {}, "mob")
	_verificar(bool(progresso.get("ok", false)), "o abate registra progresso")
	_verificar(Desafios.concluida(heroi, "prova_abate"), "cinco abates concluem a Prova do Abate")
	_verificar(Gloria.gloria(heroi) > gloria_antes, "a prova concluída rende Glória")
	_verificar(Desafios.concluidas_na_semana(heroi) >= 1, "a conclusão entra na semana")

	var repetido := Desafios.registrar_progresso(heroi, "morte", 5.0, 1001.0, {}, "mob")
	_verificar(not (repetido.get("concluidas", []) as Array).has("prova_abate"),
		"a prova concluída não rende recompensa de novo")

	var tributo := Desafios.registrar_progresso(heroi, "tributo", 300.0, 1002.0)
	_verificar(Desafios.concluida(heroi, "prova_tributo"), "o tributo conclui a Prova do Tributo")


func _testar_ranking() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	var ranking := Desafios.ranking_divino(heroi, {}, 1000.0)
	_verificar(ranking.size() == 10, "o ranking tem os nove Deuses e o jogador")
	var achou_jogador := false
	for entrada in ranking:
		if entrada is Dictionary and bool((entrada as Dictionary).get("jogador", false)):
			achou_jogador = true
			_verificar(int((entrada as Dictionary).get("posicao", 0)) >= 1,
				"o jogador tem posição no ranking")
	_verificar(achou_jogador, "o jogador aparece no ranking divino")
	_verificar(Desafios.posicao_jogador(heroi, {}, 1000.0) >= 1,
		"a posição do jogador é calculada")


func _testar_coleta() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	Supremo.normalizar_personagem(heroi)
	var cosmos_antes := Supremo.cosmos(heroi)
	var resultado := Desafios.coletar_cosmos(heroi, 1000.0)
	_verificar(bool(resultado.get("ok", false)), "a coleta estelar funciona")
	_verificar(Supremo.cosmos(heroi) > cosmos_antes, "a coleta aumenta os cosmos")
	_verificar(not bool(Desafios.pode_coletar_cosmos(heroi, 1001.0).get("ok", true)),
		"a coleta respeita a recarga")
	_verificar(bool(Desafios.pode_coletar_cosmos(heroi, 1000.0 + 1801.0).get("ok", false)),
		"depois da recarga a coleta volta")
	Desafios.coletar_cosmos(heroi, 1000.0 + 1801.0)
	_verificar(Desafios.concluida(heroi, "prova_coleta"), "duas coletas concluem a Prova do Cosmos")


func _testar_templos() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	var dados := Desafios.carregar_dados()
	var templo_id := str((Desafios.templos(dados)[0] as Dictionary).get("id", ""))
	var ouro_antes := int(heroi.get("ouro", 0))
	var construcao := Desafios.construir_templo(heroi, templo_id, 1000.0)
	_verificar(bool(construcao.get("ok", false)), "o templo é construído")
	_verificar(int(heroi.get("ouro", 0)) < ouro_antes, "o templo gasta ouro")
	var estado_t := Desafios.estado_templo(heroi, templo_id)
	_verificar(bool(estado_t.get("construido", false)), "o estado guarda o templo construído")
	_verificar(str(estado_t.get("controle", "")) == "jogador", "o jogador controla o templo")

	var sem_recurso := _personagem()
	sem_recurso["ouro"] = 0
	sem_recurso["gloria"] = 0
	Desafios.normalizar_personagem(sem_recurso)
	var bloqueado := Desafios.construir_templo(sem_recurso, templo_id, 1000.0)
	_verificar(not bool(bloqueado.get("ok", true)), "sem recursos o templo é bloqueado")

	# A relíquia consome cosmos e poeira estelar.
	Supremo.normalizar_personagem(heroi)
	Supremo.registrar_coleta(heroi, 20.0, 20.0)
	var reliquia := Desafios.coletar_reliquia(heroi, templo_id, 1001.0)
	_verificar(bool(reliquia.get("ok", false)), "a relíquia é coletada")
	var estado_r := Desafios.estado_templo(heroi, templo_id)
	_verificar(bool(estado_r.get("reliquia", false)), "o estado guarda a relíquia")

	# Defesa de uma disputa aberta.
	var defesa := Desafios.defender_templo(heroi, templo_id, 1002.0)
	_verificar(bool(defesa.get("ok", false)), "o templo em disputa é defendido")
	var estado_d := Desafios.estado_templo(heroi, templo_id)
	_verificar(str(estado_d.get("controle", "")) == "jogador", "a defesa mantém o controle")
	_verificar(is_zero_approx(float(estado_d.get("disputa_ate", -1.0))), "a defesa encerra a disputa")

	# Depois do prazo, os rivais tomam o templo.
	var rival := _personagem()
	Desafios.normalizar_personagem(rival)
	Desafios.construir_templo(rival, templo_id, 1000.0)
	var estado_rival := Desafios.estado(rival)
	var templos_estado: Dictionary = estado_rival.get("templos", {})
	var t: Dictionary = templos_estado.get(templo_id, {})
	t["construido_em"] = 1000.0
	t["disputa_ate"] = 1001.0
	templos_estado[templo_id] = t
	estado_rival["templos"] = templos_estado
	rival["desafios"] = estado_rival
	Desafios.atualizar(rival, 2000.0)
	var perdido := Desafios.estado_templo(rival, templo_id)
	_verificar(str(perdido.get("controle", "")) == "rivais", "os rivais tomam o templo sem defesa")
	var retomada := Desafios.tomar_templo(rival, templo_id, 2001.0)
	_verificar(bool(retomada.get("ok", false)), "o templo pode ser retomado")
	_verificar(str(Desafios.estado_templo(rival, templo_id).get("controle", "")) == "jogador",
		"a retomada devolve o controle ao jogador")


func _testar_nucleo() -> void:
	var sem_deus := _personagem(false)
	Desafios.normalizar_personagem(sem_deus)
	var bloqueado := Desafios.config_encontro_nucleo(sem_deus, 1000.0)
	_verificar(not bool(bloqueado.get("ok", true)), "o núcleo exige a Ascensão")

	var heroi := _personagem(true)
	Desafios.normalizar_personagem(heroi)
	Nave.normalizar_personagem(heroi)
	var sem_nave := Desafios.config_encontro_nucleo(heroi, 1000.0)
	_verificar(not bool(sem_nave.get("ok", true)), "o núcleo exige a nave no núcleo")

	heroi["nave"]["nucleo_alcancado"] = true
	var pronto := Desafios.config_encontro_nucleo(heroi, 1000.0)
	_verificar(bool(pronto.get("ok", false)), "com a nave no núcleo o encontro é liberado")
	var config: Dictionary = pronto.get("config", {})
	_verificar(bool(config.get("invencivel", false)), "o Supremo é invencível no núcleo")
	_verificar(int(config.get("turnos_resistencia", 0)) > 0, "o encontro exige resistir por turnos")
	_verificar(str(config.get("tipo", "")) == "nucleo", "o encontro é do tipo núcleo")

	var gloria_antes := Gloria.gloria(heroi)
	var vitoria := Desafios.registrar_vitoria_nucleo(heroi, 1100.0)
	_verificar(bool(vitoria.get("ok", false)), "a vitória por resistência é registrada")
	_verificar(Gloria.gloria(heroi) > gloria_antes, "a vitória rende Glória")
	_verificar(Desafios.concluida(heroi, "prova_nucleo"), "a vitória conclui a Prova do Núcleo")
	var status := Desafios.status_nucleo(heroi, 1101.0)
	_verificar(not bool(status.get("ok", true)), "depois da vitória o Supremo se afasta")
	_verificar(float(status.get("afastamento_ate", 0.0)) > 1101.0, "o afastamento tem prazo")

	var derrota := Desafios.registrar_derrota_nucleo(heroi, 1102.0)
	_verificar(bool(derrota.get("ok", false)), "a derrota no núcleo é registrada")
	_verificar(str(derrota.get("texto", "")).contains("invencível"),
		"a derrota deixa claro que o Supremo é invencível")


func _testar_combate() -> void:
	var combate: Node = load("res://scripts/combat.gd").new()
	combate.set("invencivel", true)
	combate.set("vida_inimigo", 100)
	var absorvido: int = combate.call("_aplicar_dano_inimigo", 50)
	_verificar(absorvido == 0, "o Supremo invencível absorve o dano")
	_verificar(int(combate.get("vida_inimigo")) == 100, "a vida do Supremo não cai")
	combate.set("invencivel", false)
	var aplicado: int = combate.call("_aplicar_dano_inimigo", 40)
	_verificar(aplicado == 40, "fora do núcleo o dano é aplicado")
	_verificar(int(combate.get("vida_inimigo")) == 60, "a vida do inimigo cai")
	combate.free()


func _testar_textos() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	var status := Desafios.texto_status(heroi)
	_verificar(status.contains("Desafios"), "o status mostra os desafios")
	_verificar(status.contains("Cosmos"), "o status mostra os cosmos")
	var hud := Desafios.texto_hud(heroi)
	_verificar(hud.contains("Desafios"), "o HUD mostra os desafios")
	var provas := Desafios.texto_provas(heroi)
	_verificar(provas.contains("Prova do Abate"), "o texto lista as provas")
	var ranking := Desafios.texto_ranking(heroi, {}, 1000.0)
	_verificar(ranking.contains("Ranking"), "o texto mostra o ranking")
	var templos := Desafios.texto_templos(heroi)
	_verificar(templos.contains("Templo"), "o texto lista os templos")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	Desafios.normalizar_personagem(heroi)
	Desafios.registrar_progresso(heroi, "morte", 5.0, 1000.0, {}, "mob")
	Desafios.coletar_cosmos(heroi, 1000.0)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Desafios.normalizar_personagem(salvo)
	_verificar(Desafios.concluida(salvo, "prova_abate"), "o save guarda as provas concluídas")
	_verificar((Desafios.estado(salvo).get("historico", []) as Array).size() >= 1,
		"o save guarda o histórico dos desafios")
	_limpar_save()


func _testar_mundo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var dados_desafios: Dictionary = cena.get("dados_desafios") as Dictionary
	_verificar(not dados_desafios.is_empty(), "o mundo carrega os dados dos desafios")
	var rotulo: Label = cena.get("rotulo_desafios_info") as Label
	_verificar(rotulo != null, "o painel do reino cria a seção de desafios")
	if rotulo != null:
		cena.call("_atualizar_painel_reino")
		_verificar(rotulo.text.contains("Desafios"), "a seção de desafios mostra as provas")
	var ranking: Label = cena.get("rotulo_ranking_info") as Label
	_verificar(ranking != null, "o painel do reino cria o ranking")
	var lista: VBoxContainer = cena.get("lista_templos") as VBoxContainer
	_verificar(lista != null, "o painel do reino cria a lista de templos")
	var botao_nucleo: Button = cena.get("botao_nucleo") as Button
	_verificar(botao_nucleo != null, "o painel do reino cria o botão do núcleo")
	var botao_coleta: Button = cena.get("botao_coletar_cosmos") as Button
	_verificar(botao_coleta != null, "o painel do reino cria o botão de coleta")
	var categoria := LogSystem.nome_categoria(LogSystem.carregar_dados(), "desafios")
	_verificar(categoria == "Desafios", "a Sala de Log tem a categoria Desafios")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _testar_mapa_galactico() -> void:
	var heroi := _personagem(true)
	Nave.normalizar_personagem(heroi)
	heroi["nave"]["nucleo_alcancado"] = true
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/GalaxyMap.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var botao: Button = cena.get("_botao_supremo") as Button
	_verificar(botao != null, "o mapa galáctico cria o botão do Supremo")
	if botao != null:
		_verificar(not botao.disabled, "o botão do Supremo libera no núcleo")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
