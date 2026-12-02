# Teste do Marco 14 revisado: 3 linhagens evolutivas por raça (10 -> 30 -> 60).
extends SceneTree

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
		"atributos_base": {"forca": 12, "destreza": 10, "inteligencia": 8, "vitalidade": 14, "sabedoria": 8, "carisma": 8},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 1.5, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": nivel, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 2, "ranks_habilidade": {}, "classe_id": classe_id,
		"evolucoes_classe": [], "inventario": {},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"mobs_respawn": {}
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
	var trilhas: Dictionary = dados.get("trilhas_racas", {})
	var classes: Array = dados.get("classes", [])
	_verificar(trilhas.size() == 9, "9 raças com trilhas evolutivas (obtido: %d)" % trilhas.size())
	_verificar(classes.size() == 95, "14 arquétipos + 81 estágios evolutivos (obtido: %d)" % classes.size())

	# 1) Cada raça tem 3 linhagens, cada uma com 3 estágios em 10/30/60.
	var esperado = {
		"humanos": ["humano_guerreiro_1", "humano_soldado_1", "humano_pirata_1"],
		"orcs": ["orc_guerreiro_1", "orc_xama_1", "orc_cacador_1"],
		"elfos": ["elfo_arqueiro_1", "elfo_arcanista_1", "elfo_lamina_1"],
		"druidas": ["druida_curandeiro_1", "druida_guardiao_1", "druida_explorador_1"],
		"magos": ["mago_arcanista_1", "mago_encantador_1", "mago_combatente_1"],
		"anoes": ["anao_guerreiro_1", "anao_guardiao_1", "anao_artesao_1"],
		"sereias": ["sereia_curandeira_1", "sereia_encantadora_1", "sereia_mergulhadora_1"],
		"fadas": ["fada_encantadora_1", "fada_bardo_1", "fada_exploradora_1"],
		"povo_lagarto": ["lagarto_cacador_1", "lagarto_ladino_1", "lagarto_explorador_1"]
	}
	var iniciais := {}
	var dados_ok := true
	for raca_id in esperado:
		var ids := SistemaHabilidades.classes_da_raca(dados, raca_id)
		if ids.size() != 3:
			dados_ok = false
			print("  ", raca_id, " tem ", ids.size(), " linhagens")
			continue
		for i in ids.size():
			var id := str(ids[i])
			if id != str(esperado[raca_id][i]):
				dados_ok = false
				print("  ", raca_id, " esperava ", esperado[raca_id][i], " e veio ", id)
			var classe := SistemaHabilidades.obter_classe(dados, id)
			if classe.is_empty() or int(classe.get("estagio", -1)) != 0:
				dados_ok = false
				continue
			if str(classe.get("raca", "")) != raca_id:
				dados_ok = false
			var caminho := SistemaHabilidades.caminho_linhagem(dados, id)
			if caminho.size() != 3:
				dados_ok = false
				print("  linhagem de ", id, " tem ", caminho.size(), " estágios")
				continue
			if int(caminho[0].get("nivel", 0)) != 10 or int(caminho[1].get("nivel", 0)) != 30 \
				or int(caminho[2].get("nivel", 0)) != 60:
				dados_ok = false
			if iniciais.has(id):
				dados_ok = false
			iniciais[id] = true
	_verificar(dados_ok, "cada raça tem exatamente 3 linhagens com estágios em 10/30/60")
	_verificar(iniciais.size() == 27, "as 27 classes iniciais são exclusivas por raça (obtido: %d)" % iniciais.size())

	# 2) Nomes de exemplo do humano e a árvore completa.
	var humano := SistemaHabilidades.obter_classe(dados, "humano_guerreiro_1")
	_verificar(str(humano.get("nome", "")) == "Guerreiro", "humano começa como Guerreiro")
	var caminho_humano := SistemaHabilidades.caminho_linhagem(dados, "humano_guerreiro_1")
	_verificar(str(caminho_humano[1].get("nome", "")) == "Lanceiro", "Guerreiro evolui para Lanceiro no nível 30")
	_verificar(str(caminho_humano[2].get("nome", "")) == "Lord da Guerra", "Lanceiro evolui para Lord da Guerra no nível 60")
	_verificar(str(SistemaHabilidades.obter_classe(dados, "humano_soldado_1").get("nome", "")) == "Soldado", "segunda opção humana é Soldado")
	_verificar(str(SistemaHabilidades.obter_classe(dados, "humano_pirata_1").get("nome", "")) == "Pirata", "terceira opção humana é Pirata")

	# 3) Escolha inicial: nível 10, somente linhagem da própria raça.
	var anao := _personagem("anoes", 9)
	var erro := SistemaHabilidades.escolher_classe(anao, dados, "anao_guerreiro_1")
	_verificar(not erro.is_empty() and str(anao["classe_id"]).is_empty(), "nível 9 não inicia linhagem")
	anao["nivel"] = 10
	erro = SistemaHabilidades.escolher_classe(anao, dados, "humano_guerreiro_1")
	_verificar(not erro.is_empty(), "anão não pode escolher linhagem humana")
	erro = SistemaHabilidades.escolher_classe(anao, dados, "anao_guerreiro_1")
	_verificar(erro.is_empty() and str(anao["classe_id"]) == "anao_guerreiro_1", "anão inicia a linhagem Guerreiro")
	erro = SistemaHabilidades.escolher_classe(anao, dados, "anao_guardiao_1")
	_verificar(not erro.is_empty(), "a linhagem inicial não pode ser trocada")

	# 4) Evolução automática aos 30 e 60, com bônus de atributos.
	anao["nivel"] = 30
	_verificar(not SistemaHabilidades.proxima_evolucao(dados, anao).is_empty(), "nível 30 libera a primeira evolução")
	var forca_antes := float(anao["atributos"]["forca"])
	var base_antes := float(anao["atributos_base"]["forca"])
	var nomes := SistemaHabilidades.evoluir_se_possivel(anao, dados)
	_verificar(nomes.size() == 1 and str(nomes[0]) == "Machadeiro de Guerra", "evoluiu para Machadeiro de Guerra")
	_verificar(str(anao["classe_id"]) == "anao_guerreiro_2", "classe gravada no estágio 2")
	_verificar(is_equal_approx(float(anao["atributos"]["forca"]), forca_antes + 2.0), "evolução somou +2 de Força")
	_verificar(is_equal_approx(float(anao["atributos_base"]["forca"]), base_antes + 2.0), "bônus também entrou na base de atributos")
	_verificar(anao["evolucoes_classe"].size() == 1, "histórico registrou a evolução")

	anao["nivel"] = 60
	nomes = SistemaHabilidades.evoluir_se_possivel(anao, dados)
	_verificar(nomes.size() == 1 and str(nomes[0]) == "Senhor da Forja", "evoluiu para Senhor da Forja")
	_verificar(str(anao["classe_id"]) == "anao_guerreiro_3", "classe gravada no estágio 3")
	_verificar(SistemaHabilidades.proxima_evolucao(dados, anao).is_empty(), "não existe evolução depois do nível 60")
	_verificar(anao["evolucoes_classe"].size() == 2, "histórico tem as duas evoluções")

	# 5) Habilidades do arquétipo continuam valendo em todos os estágios.
	var em_combate := SistemaHabilidades.habilidades_de_combate(anao, dados)
	var achou_golpe := false
	for entrada in em_combate:
		if str(entrada["habilidade"].get("id", "")) == "guer_golpe_poderoso" and str(entrada.get("tipo", "")) == "classe":
			achou_golpe = true
	_verificar(achou_golpe, "Golpe Poderoso continua no combate pela linhagem")

	# 6) Save antigo com classe de arquétipo não é apagado.
	var antigo := _personagem("anoes", 12, "guerreiro")
	_verificar(not SistemaHabilidades.obter_classe(dados, "guerreiro").is_empty(), "classe antiga ainda existe")
	_verificar(SistemaHabilidades.evoluir_se_possivel(antigo, dados).is_empty(), "classe antiga sem trilha não evolui à força")
	_verificar(str(antigo["classe_id"]) == "guerreiro", "classe antiga preservada")

	# 7) Painel K: 3 linhagens, prévia completa e evolução ao subir de nível.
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
	_verificar(seletor.item_count == 4, "seletor tem 1 espaço + 3 linhagens (obtido: %d)" % seletor.item_count)
	var opcoes := {}
	for i in range(1, seletor.item_count):
		opcoes[str(seletor.get_item_metadata(i))] = true
	_verificar(opcoes.has("anao_guerreiro_1") and opcoes.has("anao_guardiao_1") and opcoes.has("anao_artesao_1"),
		"as 3 linhagens do anão estão no seletor")
	_verificar(not opcoes.has("humano_guerreiro_1"), "linhagem de outra raça não aparece")

	var indice := _indice_classe(seletor, "anao_guerreiro_1")
	seletor.select(indice)
	cena.call("_ao_selecionar_classe", indice)
	_verificar(previa.visible and previa.text.contains("Guerreiro"), "prévia mostra a linhagem escolhida")
	_verificar(previa.text.contains("Machadeiro de Guerra") and previa.text.contains("Senhor da Forja"),
		"prévia mostra os 3 estágios da árvore")
	_verificar(previa.text.contains("Golpe Poderoso") and previa.text.contains("nível 10"),
		"prévia lista as habilidades herdadas")
	_verificar(not botao.disabled, "botão libera depois de selecionar")

	cena.call("_escolher_classe")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "anao_guerreiro_1", "painel confirmou a linhagem")
	_verificar(not seletor.visible and not botao.visible and not previa.visible, "seletor some depois da escolha")
	_verificar(str(cena.rotulo_estado_classe.text).contains("evolução 1/3"), "estado mostra o estágio 1 de 3")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Machadeiro de Guerra no nível 30"),
		"estado anuncia a evolução do nível 30")

	cena.personagem["nivel"] = 30
	cena.call("_verificar_evolucao_classe", false)
	cena.call("_atualizar_habilidades")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "anao_guerreiro_2", "Main evoluiu automaticamente no nível 30")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Machadeiro de Guerra"), "estado mostra a nova classe")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Senhor da Forja no nível 60"),
		"estado anuncia a evolução do nível 60")

	cena.personagem["nivel"] = 60
	cena.call("_verificar_evolucao_classe", false)
	cena.call("_atualizar_habilidades")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "anao_guerreiro_3", "Main evoluiu para a forma final no nível 60")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Forma final da linhagem"), "estado marca a forma final")
	var salvo := SaveSystem.carregar()
	_verificar(str(salvo.get("classe_id", "")) == "anao_guerreiro_3", "evolução foi salva no personagem")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
