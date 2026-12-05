# Teste do Marco 15: mapa maior, áreas, mobs variados e respawn persistido.
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const MobSystem = preload("res://scripts/mob_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	_run()


func _personagem(nivel: int) -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": nivel, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 4, "ranks_habilidade": {}, "classe_id": "guerreiro",
		"inventario": {"pocao_menor": 2},
		"equipamento": {"arma": "picareta", "armadura": "armadura_couro", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"mobs_respawn": {}
	}


func _achar_mob(cena: Node, id_spawn: String) -> Node:
	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob) and str(mob.get("spawn_id")) == id_spawn:
			return mob
	return null


func _run() -> void:
	var dados_areas := MobSystem.carregar_areas()
	var dados_mobs := MobSystem.carregar_mobs()
	var areas := MobSystem.listar_areas(dados_areas)
	var mobs := MobSystem.listar_mobs(dados_mobs)
	_verificar(Cfg.TAMANHO_TERRENO == 1024.0, "terreno do mundo tem 1024×1024")
	_verificar(areas.size() == 5, "5 áreas cadastradas (obtido: %d)" % areas.size())
	_verificar(mobs.size() == 9, "9 mobs cadastrados (obtido: %d)" % mobs.size())
	_verificar(MobSystem.total_spawns(mobs) == 12, "12 pontos de spawn (obtido: %d)" % MobSystem.total_spawns(mobs))

	# 1) Integridade dos dados: ids únicos, áreas existentes e stats válidos.
	var ids_areas := {}
	var areas_ok := true
	for entrada in areas:
		var area: Dictionary = entrada
		var id := str(area.get("id", ""))
		if id.is_empty() or ids_areas.has(id):
			areas_ok = false
		ids_areas[id] = true
		if float(area.get("raio", 0.0)) <= 0.0 or int(area.get("nivel_max", 0)) < int(area.get("nivel_min", 0)):
			areas_ok = false
	_verificar(areas_ok, "áreas têm ids únicos, raio e faixa de nível válidos")

	var mobs_ok := true
	var total_spawns := 0
	for entrada in mobs:
		var mob: Dictionary = entrada
		if not ids_areas.has(str(mob.get("area", ""))):
			mobs_ok = false
			print("  mob em área inexistente: ", mob.get("id", ""))
		if int(mob.get("vida", 0)) <= 0 or int(mob.get("dano", 0)) <= 0:
			mobs_ok = false
		if float(mob.get("respawn", 0.0)) <= 0.0:
			mobs_ok = false
		var spawns: Array = mob.get("spawns", [])
		total_spawns += spawns.size()
		if spawns.is_empty():
			mobs_ok = false
		for ponto in spawns:
			if not ponto is Array or ponto.size() < 2:
				mobs_ok = false
				continue
			var area_no_ponto := MobSystem.area_na_posicao(areas, Vector3(float(ponto[0]), 0.0, float(ponto[1])))
			if str(area_no_ponto.get("id", "")) != str(mob.get("area", "")):
				mobs_ok = false
				print("  spawn fora da área: ", mob.get("id", ""), " em ", ponto)
	_verificar(mobs_ok and total_spawns == 12, "todo mob tem vida, dano, respawn e spawn dentro da própria área")

	# 2) Consulta de área por posição.
	_verificar(str(MobSystem.area_na_posicao(areas, Vector3(0, 0, 0)).get("id", "")) == "campos", "origem fica nos Campos")
	_verificar(str(MobSystem.area_na_posicao(areas, Vector3(0, 0, -90)).get("id", "")) == "floresta", "centro da Floresta reconhecido")
	_verificar(str(MobSystem.area_na_posicao(areas, Vector3(95, 0, 0)).get("id", "")) == "deserto", "centro do Deserto reconhecido")
	_verificar(str(MobSystem.area_na_posicao(areas, Vector3(-100, 0, 75)).get("id", "")) == "pantano", "centro do Pântano reconhecido")
	_verificar(str(MobSystem.area_na_posicao(areas, Vector3(-95, 0, -95)).get("id", "")) == "montanha", "centro da Montanha reconhecido")
	_verificar(MobSystem.area_na_posicao(areas, Vector3(150, 0, 150)).is_empty(), "ponto fora de todas as áreas fica sem bioma")

	# 3) Configuração de encontro do mundo.
	var javali: Dictionary = mobs[0]
	var config := MobSystem.config_encontro(javali, "javali_selvagem:0", "res://scenes/Main.tscn")
	_verificar(str(config.get("id", "")) == "javali_selvagem:0", "config guarda o id do spawn")
	_verificar(str(config.get("tipo", "")) == "mundo", "config marca encontro do mundo")
	_verificar(str(config.get("nome", "")) == "Javali Selvagem", "config leva o nome do mob")
	_verificar(int(config.get("nivel", 0)) == 3, "config leva o nível do mob")
	_verificar(int(config.get("vida", 0)) == 70 and int(config.get("dano", 0)) == 13, "config leva vida e dano")
	_verificar(is_equal_approx(float(config.get("respawn", 0.0)), 30.0), "config leva o respawn de 30 s")
	_verificar(str(config.get("cena_retorno", "")) == "res://scenes/Main.tscn", "config volta para o mundo")
	_verificar(MobSystem.id_spawn("javali_selvagem", 0) == "javali_selvagem:0", "id de spawn é estável")

	# 4) Mundo: áreas, mobs, prompt e HUD.
	var heroi := _personagem(12)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	_verificar(cena.get("mobs_no_mundo").size() == 12, "mundo criou os 12 mobs")
	_verificar(str(cena.rotulo_area.text).contains("Campos do Vale"), "HUD começa na área Campos do Vale")

	# Super velocidade de teste (V): liga e desliga.
	cena.jogador_atual.call("alternar_velocidade_teste")
	_verificar(is_equal_approx(float(cena.jogador_atual.get("multiplicador_teste")), Cfg.VELOCIDADE_TESTE_MULTIPLICADOR),
		"super velocidade de teste liga (×%.0f)" % Cfg.VELOCIDADE_TESTE_MULTIPLICADOR)
	cena.jogador_atual.call("alternar_velocidade_teste")
	_verificar(is_equal_approx(float(cena.jogador_atual.get("multiplicador_teste")), 1.0),
		"super velocidade de teste desliga")

	# No mapa procedural o centro da Floresta é escolhido pela seed;
	# usa o centro real de areas_mundo em vez do valor fixo antigo.
	var centro_floresta := Vector3(0.0, 0.05, -90.0)
	for entrada in cena.get("areas_mundo"):
		if entrada is Dictionary and str(entrada.get("id", "")) == "floresta":
			var centro: Array = entrada.get("centro", [])
			if centro.size() >= 2:
				centro_floresta = Vector3(float(centro[0]), 0.05, float(centro[1]))
	cena.jogador_atual.position = centro_floresta
	await process_frame
	await process_frame
	_verificar(str(cena.rotulo_area.text).contains("Floresta Sombria"), "HUD muda ao entrar na Floresta")
	_verificar(str(cena.rotulo_area.text).contains("níveis 4–8"), "HUD mostra a faixa de nível da área")

	var alvo := _achar_mob(cena, "javali_selvagem:0")
	_verificar(alvo != null, "spawn do javali encontrado no mundo")
	if alvo != null:
		cena.jogador_atual.position = alvo.global_position + Vector3(1.3, 0.0, 0.0)
		await process_frame
		await process_frame
		_verificar(cena.call("_mob_proximo") == alvo, "mob próximo é detectado")
		var config_mundo: Dictionary = cena.call("_config_combate_mob", alvo)
		_verificar(str(config_mundo.get("tipo", "")) == "mundo" and
			str(config_mundo.get("id", "")) == "javali_selvagem:0", "E monta o encontro do mob correto")
		_verificar(str(cena.rotulo_interacao.text).contains("lutar contra Javali Selvagem"),
			"prompt mostra o combate em vez da coleta")

		cena.call("_alternar_ficha")
		_verificar(cena.painel_ficha.visible, "ficha abriu para testar os rótulos")
		_verificar(not bool(alvo.call("rotulo_visivel")), "rótulo do mob some com painel aberto")
		cena.call("_alternar_ficha")
		_verificar(bool(alvo.call("rotulo_visivel")), "rótulo do mob volta ao fechar o painel")

	cena.queue_free()
	await process_frame

	# 5) Vitória no mundo grava o instante de respawn no personagem.
	var heroi_mundo := _personagem(12)
	SaveSystem.salvar(heroi_mundo)
	set_meta("config_encontro", MobSystem.config_encontro(javali, "javali_selvagem:0", "res://scenes/Main.tscn"))
	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	await process_frame
	_verificar(str(combate.get("tipo_encontro")) == "mundo", "combate entende encontro do mundo")
	_verificar(int(combate.get("nivel_inimigo")) == 3, "combate mostra o nível do inimigo")
	_verificar(is_equal_approx(float(combate.get("respawn_segundos")), 30.0), "combate recebe o tempo de respawn")
	combate.call("_finalizar_combate", true)
	var salvo := SaveSystem.carregar()
	var respawns: Dictionary = salvo.get("mobs_respawn", {})
	_verificar(respawns.has("javali_selvagem:0"), "vitória gravou o spawn derrotado")
	var instante := float(respawns.get("javali_selvagem:0", 0.0))
	var agora := Time.get_unix_time_from_system()
	_verificar(instante >= agora + 25.0 and instante <= agora + 35.0, "respawn salvo fica ~30 s no futuro")
	_verificar(not salvo.get("progresso_masmorra", {}).has("javali_selvagem:0"),
		"mob do mundo não entra no progresso da masmorra")
	combate.queue_free()
	await process_frame

	# 6) Ao voltar ao mundo, o spawn derrotado fica escondido; depois libera.
	var cena2: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena2)
	await process_frame
	await process_frame
	var alvo2 := _achar_mob(cena2, "javali_selvagem:0")
	_verificar(alvo2 != null and not bool(alvo2.call("disponivel")), "mob derrotado nasce indisponível")
	_verificar(alvo2 != null and not alvo2.visible, "mob derrotado fica invisível no mundo")
	if alvo2 != null:
		var respawns2: Dictionary = cena2.personagem.get("mobs_respawn", {})
		respawns2["javali_selvagem:0"] = Time.get_unix_time_from_system() - 1.0
		cena2.personagem["mobs_respawn"] = respawns2
		cena2.call("_atualizar_respawn_mobs")
		_verificar(bool(alvo2.call("disponivel")) and alvo2.visible, "mob volta quando o tempo de respawn passa")
	cena2.queue_free()
	await process_frame

	# 7) Derrota no mundo não grava respawn.
	SaveSystem.salvar(_personagem(12))
	set_meta("config_encontro", MobSystem.config_encontro(javali, "javali_selvagem:0", "res://scenes/Main.tscn"))
	var combate_derrota: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate_derrota)
	await process_frame
	await process_frame
	combate_derrota.call("_finalizar_combate", false)
	var salvo_derrota := SaveSystem.carregar()
	_verificar(salvo_derrota.get("mobs_respawn", {}).is_empty(), "derrota não grava respawn")
	combate_derrota.queue_free()
	await process_frame

	# 8) Guardião da masmorra continua usando progresso_masmorra.
	SaveSystem.salvar(_personagem(12))
	set_meta("config_encontro", {
		"id": "cripta_guardiao_derrotado", "nome": "Guardião da Cripta",
		"vida": 120, "dano": 20, "recompensa_xp": 200, "escala": 2.0,
		"cena_retorno": "res://scenes/Dungeon.tscn"
	})
	var combate_masmorra: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate_masmorra)
	await process_frame
	await process_frame
	_verificar(str(combate_masmorra.get("tipo_encontro")) == "masmorra", "encontro sem tipo continua masmorra")
	combate_masmorra.call("_finalizar_combate", true)
	var salvo_masmorra := SaveSystem.carregar()
	_verificar(bool(salvo_masmorra.get("progresso_masmorra", {}).get("cripta_guardiao_derrotado", false)),
		"guardião derrotado grava o progresso da masmorra")
	_verificar(salvo_masmorra.get("mobs_respawn", {}).is_empty(), "masmorra não grava respawn de mob")
	combate_masmorra.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
