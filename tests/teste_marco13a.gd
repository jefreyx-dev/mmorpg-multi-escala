# Teste do Marco 13A: profissões, afinidades, ferramenta, achados raros e nós do mundo.
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const Profissoes = preload("res://scripts/profession_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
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


func _personagem(raca_id: String, nivel: int, arma: String) -> Dictionary:
	return {
		"nome": "Teste", "raca_id": raca_id, "raca": raca_id, "genero": "Masculino",
		"atributos": {"forca": 10, "destreza": 10, "inteligencia": 10, "vitalidade": 10, "sabedoria": 10, "carisma": 10},
		"multiplicadores": {"forca": 1.2, "destreza": 1.2, "inteligencia": 1.2, "vitalidade": 1.2, "sabedoria": 1.2, "carisma": 1.5},
		"nivel": nivel, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"inventario": {}, "equipamento": {"arma": arma, "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true
	}


func _total_itens(personagem: Dictionary) -> int:
	var total := 0
	for quantidade in personagem.get("inventario", {}).values():
		total += int(quantidade)
	return total


func _ids(itens: Array) -> Dictionary:
	var resultado := {}
	for item in itens:
		resultado[str(item.get("id", ""))] = true
	return resultado


func _run() -> void:
	var dados := Profissoes.carregar_dados()
	var catalogo := Inventario.carregar_catalogo()
	var profissoes: Array = dados.get("profissoes", [])
	var racas: Dictionary = dados.get("racas", {})
	_verificar(profissoes.size() == 14, "14 profissões cadastradas (obtido: %d)" % profissoes.size())
	_verificar(racas.size() == 9, "9 raças com afinidades (obtido: %d)" % racas.size())

	# 1) Principal única por raça, conforme o GDD.
	var esperado := {
		"anoes": "mineracao", "magos": "alquimia", "povo_lagarto": "caca",
		"fadas": "agricultura", "sereias": "pesca", "humanos": "comercio",
		"orcs": "lenha", "elfos": "coleta_ervas", "druidas": "criacao_animais"
	}
	var principals := {}
	var mapa_ok := true
	for raca_id in esperado:
		var bloco: Dictionary = racas.get(raca_id, {})
		var principal := str(bloco.get("principal", ""))
		if principal != str(esperado[raca_id]):
			mapa_ok = false
			print("  principal errada em ", raca_id, ": ", principal)
		principals[principal] = true
	_verificar(mapa_ok, "principal de cada raça bate com o GDD")
	_verificar(principals.size() == 9, "as 9 principais são diferentes entre si")

	# 2) Todos os ids citados existem.
	var ids_ok := true
	for raca_id in racas.keys():
		var bloco: Dictionary = racas[raca_id]
		for chave in ["principal", "secundaria"]:
			if Profissoes.obter_profissao(dados, str(bloco.get(chave, ""))).is_empty():
				ids_ok = false
				print("  profissão inexistente: ", bloco.get(chave, ""))
		for prof_fraca in bloco.get("fracas", {}).keys():
			if Profissoes.obter_profissao(dados, str(prof_fraca)).is_empty():
				ids_ok = false
				print("  fraca inexistente: ", prof_fraca)
	for entrada in profissoes:
		var prof: Dictionary = entrada
		var ferramenta := str(prof.get("ferramenta", ""))
		if not ferramenta.is_empty() and Inventario.buscar_item(catalogo, ferramenta).is_empty():
			ids_ok = false
			print("  ferramenta inexistente: ", ferramenta)
		for item_id in prof.get("materiais", []):
			if Inventario.buscar_item(catalogo, str(item_id)).is_empty():
				ids_ok = false
				print("  material inexistente: ", item_id)
		for item_id in prof.get("achados", []):
			if Inventario.buscar_item(catalogo, str(item_id)).is_empty():
				ids_ok = false
				print("  achado inexistente: ", item_id)
		if bool(prof.get("coletavel", false)):
			if prof.get("materiais", []).is_empty() or prof.get("achados", []).is_empty():
				ids_ok = false
				print("  nó sem material/achado: ", prof.get("id", ""))
	_verificar(ids_ok, "toda ferramenta, material e achado existe no itens.json")

	# 3) Afinidades: principal, secundária, fraca e neutra.
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "anoes", "mineracao"), 1.25), "anão: mineração +25%")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "anoes", "forja"), 1.10), "anão: forja +10%")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "anoes", "pesca"), 0.75), "anão: pesca -25%")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "anoes", "agricultura"), 0.85), "anão: agricultura -15%")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "anoes", "caca"), 1.0), "anão: caça neutra")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "humanos", "caca"), 0.90), "humano: caça -10%")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "magos", "alquimia"), 1.25), "mago: alquimia +25%")
	_verificar(is_equal_approx(Profissoes.afinidade(dados, "elfos", "mineracao"), 0.75), "elfo: mineração -25%")
	_verificar(Profissoes.texto_afinidade(dados, "anoes", "mineracao") == "Principal (+25%)", "texto da principal")
	_verificar(Profissoes.texto_afinidade(dados, "anoes", "pesca") == "Fraca (-25%)", "texto da fraca")

	# 4) Ferramenta equipada soma +20%.
	var anao := _personagem("anoes", 12, "")
	_verificar(is_equal_approx(Profissoes.multiplicador_coleta(anao, dados, "mineracao"), 1.25), "sem picareta: ×1.25")
	anao["equipamento"]["arma"] = "picareta"
	_verificar(Profissoes.ferramenta_equipada(anao, dados, "mineracao"), "picareta reconhecida como ferramenta")
	_verificar(is_equal_approx(Profissoes.multiplicador_coleta(anao, dados, "mineracao"), 1.50), "com picareta: ×1.50")
	_verificar(not Profissoes.ferramenta_equipada(anao, dados, "pesca"), "picareta não vale como vara de pesca")

	# 5) Chance de achado raro e proteção contra azar.
	var chance_anao := Profissoes.chance_achado(anao, dados, "mineracao")
	_verificar(is_equal_approx(chance_anao, 0.12), "anão principal: 12% de achado raro")
	anao["sorte_profissao"] = {"mineracao": 4}
	_verificar(is_equal_approx(Profissoes.chance_achado(anao, dados, "mineracao"), 0.24), "+4 tentativas sem achado: 24%")
	anao["sorte_profissao"] = {"mineracao": 100}
	_verificar(is_equal_approx(Profissoes.chance_achado(anao, dados, "mineracao"), 0.60), "chance limitada a 60%")
	anao["sorte_profissao"] = {"mineracao": 2}
	Profissoes.registrar_achado(anao, "mineracao")
	_verificar(Profissoes.sorte_atual(anao, "mineracao") == 0, "achado raro zera a proteção contra azar")
	Profissoes.registrar_falha(anao, "mineracao")
	_verificar(Profissoes.sorte_atual(anao, "mineracao") == 1, "falha soma uma tentativa")

	# 6) Achados exclusivos dos anões.
	var elegiveis_anao := Profissoes.achados_elegiveis(dados, "mineracao", "anoes", catalogo)
	var ids_anao := _ids(elegiveis_anao)
	_verificar(ids_anao.has("diamante_bruto") and ids_anao.has("minerio_estelar"),
		"anão pode achar diamante bruto e minério estelar")
	var elegiveis_fada := Profissoes.achados_elegiveis(dados, "mineracao", "fadas", catalogo)
	var ids_fada := _ids(elegiveis_fada)
	_verificar(not ids_fada.has("diamante_bruto") and not ids_fada.has("minerio_estelar")
		and ids_fada.has("gema_lunar"), "fada não acha os exclusivos dos anões")

	# 7) Coleta com RNG fixo: sempre rende material e conta a coleta.
	var coletor := _personagem("anoes", 12, "picareta")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var total_antes := _total_itens(coletor)
	var quantidades_ok := true
	for i in 10:
		var resultado := Profissoes.coletar(coletor, dados, "mineracao", catalogo, rng)
		if not bool(resultado.get("ok", false)) or int(resultado.get("quantidade", 0)) < 1:
			quantidades_ok = false
	_verificar(quantidades_ok, "10 coletas com quantidade mínima 1")
	_verificar(_total_itens(coletor) >= total_antes + 10, "materiais entraram no inventário")
	_verificar(int(coletor["coletas_profissao"].get("mineracao", 0)) == 10, "contador de coletas = 10")

	# 8) Achado raro garantido com sorte alta: sempre elegível e zera a sorte.
	var sortudo := _personagem("anoes", 12, "picareta")
	sortudo["sorte_profissao"] = {"mineracao": 20}
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 7
	var achado := {}
	for i in 100:
		achado = Profissoes.sortear_achado(sortudo, dados, "mineracao", catalogo, rng2)
		if not achado.is_empty():
			break
	var ids_possiveis := ["gema_lunar", "diamante_bruto", "minerio_estelar"]
	_verificar(not achado.is_empty() and ids_possiveis.has(str(achado.get("id", ""))),
		"achado raro de mineração é um item da lista")
	_verificar(Profissoes.sorte_atual(sortudo, "mineracao") == 0, "sorte zerada depois do achado")

	# 9) Mundo: nós de coleta, interação e painel P.
	var anao_mundo := _personagem("anoes", 12, "picareta")
	anao_mundo["raca"] = "Anões"
	SaveSystem.salvar(anao_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var nos: Array = cena.get("nos_farm")
	var coletaveis := Profissoes.profissoes_coletaveis(dados)
	# A pesca saiu dos nós de farm e ganhou pontos próprios na água.
	var esperado_nos := 0
	for prof in coletaveis:
		if str(prof.get("id", "")) != "pesca":
			esperado_nos += 1
	_verificar(nos.size() == esperado_nos,
		"mundo tem um nó por profissão coletável, exceto pesca (%d)" % nos.size())
	var profs_nos := {}
	for no in nos:
		profs_nos[str(no.get("profissao_id"))] = true
	_verificar(profs_nos.size() == esperado_nos, "cada nó tem uma profissão diferente")
	var pontos: Array = cena.get("pontos_pesca")
	_verificar(not pontos.is_empty(), "a pesca tem pontos próprios na água (%d)" % pontos.size())

	var no_mineracao: Node = null
	for no in nos:
		if str(no.get("profissao_id")) == "mineracao":
			no_mineracao = no
	_verificar(no_mineracao != null, "nó de mineração encontrado")
	if no_mineracao != null:
		cena.jogador_atual.position = no_mineracao.global_position + Vector3(1.2, 0.0, 0.0)
		await process_frame
		var proximo: Node = cena.call("_no_farm_proximo")
		_verificar(proximo == no_mineracao, "jogador perto do nó de mineração")

		var antes := _total_itens(cena.personagem)
		cena.call("_coletar_no", no_mineracao)
		_verificar(not bool(no_mineracao.call("disponivel")), "nó entra em recarga após coletar")
		_verificar(_total_itens(cena.personagem) > antes, "coleta adicionou material ao personagem")
		_verificar(int(cena.personagem["coletas_profissao"].get("mineracao", 0)) == 1, "contador do mundo registrou a coleta")
		_verificar(str(cena.rotulo_mensagem_farm.text).begins_with("Coletou"), "mensagem da coleta aparece")
		no_mineracao.call("avancar_tempo", 999.0)
		_verificar(bool(no_mineracao.call("disponivel")), "nó volta a ficar disponível depois da recarga")

	cena.call("_alternar_profissoes")
	_verificar(cena.painel_profissoes.visible, "painel P abriu")
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_PERFIL, "P usa o zoom de perfil")
	_verificar(bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento bloqueado com P aberto")
	_verificar(str(cena.rotulo_profissoes.text).contains("Principal"), "painel mostra a afinidade principal")
	cena.call("_alternar_profissoes")
	_verificar(not cena.painel_profissoes.visible, "painel P fechou")
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_INICIAL, "fechar P devolve o zoom normal")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
