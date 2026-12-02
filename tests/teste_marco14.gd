# Teste do Marco 14: escolha de classe no nível 10 com 3 opções por raça.
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const SistemaHabilidades = preload("res://scripts/skill_system.gd")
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


func _personagem(raca_id: String, nivel: int, classe_id: String = "") -> Dictionary:
	return {
		"nome": "Teste", "raca_id": raca_id, "raca": raca_id, "genero": "Masculino",
		"atributos": {"forca": 12, "destreza": 10, "inteligencia": 8, "vitalidade": 14, "sabedoria": 8, "carisma": 8},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 1.5, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": nivel, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 2, "ranks_habilidade": {}, "classe_id": classe_id,
		"inventario": {}, "equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true
	}


func _contem_texto(no: Node, procurado: String) -> bool:
	if no is Label and str(no.text).contains(procurado):
		return true
	for filho in no.get_children():
		if _contem_texto(filho, procurado):
			return true
	return false


func _indice_classe(seletor: OptionButton, classe_id: String) -> int:
	for i in seletor.item_count:
		if str(seletor.get_item_metadata(i)) == classe_id:
			return i
	return -1


func _run() -> void:
	var dados := SistemaHabilidades.carregar_dados()
	var mapa: Dictionary = dados.get("classes_por_raca", {})
	var classes: Array = dados.get("classes", [])
	_verificar(mapa.size() == 9, "classes_por_raca tem as 9 raças (obtido: %d)" % mapa.size())

	# 1) 3 classes por raça, sem repetição, todas existentes e as 14 usadas.
	var esperado := {
		"humanos": ["paladino", "mercador", "andarilho"],
		"orcs": ["guerreiro", "guardiao", "cacador"],
		"elfos": ["cacador", "arcanista", "explorador"],
		"druidas": ["curandeiro", "guardiao", "explorador"],
		"magos": ["arcanista", "encantador", "combatente_arcano"],
		"anoes": ["guerreiro", "guardiao", "artesao"],
		"sereias": ["curandeiro", "encantador", "bardo"],
		"fadas": ["encantador", "bardo", "explorador"],
		"povo_lagarto": ["cacador", "ladino", "explorador"]
	}
	var usadas := {}
	var dados_ok := true
	for raca_id in esperado:
		var lista: Array = mapa.get(raca_id, [])
		if lista.size() != 3:
			dados_ok = false
			print("  ", raca_id, " tem ", lista.size(), " classes")
			continue
		var vistos := {}
		for classe_id in lista:
			if vistos.has(classe_id) or SistemaHabilidades.obter_classe(dados, str(classe_id)).is_empty():
				dados_ok = false
				print("  classe inválida/repetida em ", raca_id, ": ", classe_id)
			vistos[classe_id] = true
			usadas[classe_id] = true
		if vistos.size() != 3:
			dados_ok = false
		for classe_id in esperado[raca_id]:
			if not lista.has(classe_id):
				dados_ok = false
				print("  ", raca_id, " deveria ter ", classe_id)
	_verificar(dados_ok, "cada raça tem exatamente as 3 classes previstas")
	_verificar(usadas.size() == classes.size() and classes.size() == 14,
		"as 14 classes aparecem entre as raças (obtido: %d)" % usadas.size())

	# 2) Consultas do sistema.
	_verificar(SistemaHabilidades.classes_da_raca(dados, "anoes").size() == 3, "anão recebe 3 opções")
	_verificar(SistemaHabilidades.classes_da_raca(dados, "raca_inexistente").size() == 14,
		"raça sem mapa recebe todas as classes (compatibilidade)")
	_verificar(SistemaHabilidades.classe_disponivel(dados, "anoes", "guerreiro"), "anão pode ser guerreiro")
	_verificar(not SistemaHabilidades.classe_disponivel(dados, "anoes", "arcanista"), "anão não pode ser arcanista")
	_verificar(SistemaHabilidades.classe_disponivel(dados, "humanos", "andarilho"), "humano pode ser andarilho")

	# 3) Regras de escolha: nível 10, classe da raça e escolha definitiva.
	var anao := _personagem("anoes", 9)
	var erro := SistemaHabilidades.escolher_classe(anao, dados, "guerreiro")
	_verificar(not erro.is_empty() and str(anao["classe_id"]).is_empty(), "nível 9 não escolhe classe")

	anao["nivel"] = 10
	erro = SistemaHabilidades.escolher_classe(anao, dados, "arcanista")
	_verificar(not erro.is_empty() and str(anao["classe_id"]).is_empty(), "classe de outra raça é recusada")
	erro = SistemaHabilidades.escolher_classe(anao, dados, "")
	_verificar(not erro.is_empty(), "classe vazia é recusada")

	erro = SistemaHabilidades.escolher_classe(anao, dados, "guerreiro")
	_verificar(erro.is_empty() and str(anao["classe_id"]) == "guerreiro", "anão nível 10 vira guerreiro")
	erro = SistemaHabilidades.escolher_classe(anao, dados, "guardiao")
	_verificar(not erro.is_empty() and str(anao["classe_id"]) == "guerreiro", "classe não pode ser trocada")

	_verificar(SistemaHabilidades.pode_escolher_classe(_personagem("anoes", 10)), "nível 10 sem classe pode escolher")
	_verificar(not SistemaHabilidades.pode_escolher_classe(_personagem("anoes", 9)), "nível 9 não pode escolher")
	_verificar(not SistemaHabilidades.pode_escolher_classe(anao), "quem já escolheu não escolhe de novo")

	# 4) Combate usa as habilidades da classe escolhida.
	anao["nivel"] = 12
	var em_combate := SistemaHabilidades.habilidades_de_combate(anao, dados)
	var achou_golpe := false
	for entrada in em_combate:
		if str(entrada["habilidade"].get("id", "")) == "guer_golpe_poderoso" and str(entrada.get("tipo", "")) == "classe":
			achou_golpe = true
	_verificar(achou_golpe, "Golpe Poderoso entra no combate como habilidade de classe")

	# 5) Painel K: seletor com 3 classes, prévia e confirmação.
	var anao_mundo := _personagem("anoes", 12)
	anao_mundo["raca"] = "Anões"
	SaveSystem.salvar(anao_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	cena.call("_alternar_habilidades")
	await process_frame
	var seletor: OptionButton = cena.get("seletor_classe")
	var botao: Button = cena.get("botao_escolher_classe")
	var previa: Label = cena.get("rotulo_previa_classe")
	_verificar(seletor.visible and botao.visible, "seletor e botão aparecem no nível 12")
	_verificar(seletor.item_count == 4, "seletor tem 1 espaço + 3 classes (obtido: %d)" % seletor.item_count)
	var opcoes := {}
	for i in range(1, seletor.item_count):
		opcoes[str(seletor.get_item_metadata(i))] = true
	_verificar(opcoes.has("guerreiro") and opcoes.has("guardiao") and opcoes.has("artesao")
		and opcoes.size() == 3, "as 3 opções do anão estão no seletor")
	_verificar(not previa.visible and botao.disabled, "sem seleção: sem prévia e botão desligado")

	var indice := _indice_classe(seletor, "guerreiro")
	seletor.select(indice)
	cena.call("_ao_selecionar_classe", indice)
	_verificar(previa.visible and previa.text.contains("Guerreiro"), "prévia mostra a classe escolhida")
	_verificar(previa.text.contains("Golpe Poderoso") and previa.text.contains("nível 10"),
		"prévia lista as habilidades e níveis")
	_verificar(not botao.disabled, "botão libera depois de selecionar")

	cena.call("_escolher_classe")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "guerreiro", "painel confirmou o guerreiro")
	_verificar(not seletor.visible and not botao.visible and not previa.visible,
		"seletor some depois da escolha")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Guerreiro"), "estado mostra a classe escolhida")
	var lista: VBoxContainer = cena.get("lista_habilidades")
	_verificar(_contem_texto(lista, "Golpe Poderoso"), "lista de habilidades mostra a classe escolhida")
	var salvo := SaveSystem.carregar()
	_verificar(str(salvo.get("classe_id", "")) == "guerreiro", "escolha foi salva no personagem")

	cena.queue_free()
	await process_frame

	# 6) Save antigo com classe fora da lista continua válido (sem migração forçada).
	var antigo := _personagem("anoes", 12, "bardo")
	antigo["raca"] = "Anões"
	SaveSystem.salvar(antigo)
	var cena2: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena2)
	await process_frame
	await process_frame
	cena2.call("_alternar_habilidades")
	await process_frame
	var seletor2: OptionButton = cena2.get("seletor_classe")
	_verificar(str(cena2.personagem["classe_id"]) == "bardo", "classe antiga preservada no save")
	_verificar(not seletor2.visible, "quem já tem classe não vê o seletor")
	_verificar(str(cena2.rotulo_estado_classe.text).contains("Bardo"), "estado mostra a classe antiga")
	_verificar(_contem_texto(cena2.get("lista_habilidades"), "Canção") or
		_contem_texto(cena2.get("lista_habilidades"), "Bardo"),
		"habilidades da classe antiga continuam listadas")

	cena2.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
