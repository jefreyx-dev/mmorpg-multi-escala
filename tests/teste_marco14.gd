# Teste do Marco 14 revisado: árvore binária de 5 estágios.
# 1 classe no nível 10, 2 no 30, 4 no 50, 8 no 70 e 16 no 90.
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
		"historico_classes": [], "evolucoes_classe": [], "inventario": {},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _ids(habilidades: Array) -> Dictionary:
	var mapa := {}
	for habilidade in habilidades:
		if habilidade is Dictionary:
			mapa[str(habilidade.get("id", ""))] = true
	return mapa


func _run() -> void:
	var dados := SistemaHabilidades.carregar_dados()
	var trilhas: Dictionary = dados.get("trilhas_racas", {})
	var classes: Array = dados.get("classes", [])
	_verificar(trilhas.size() == 9, "9 raças com trilhas evolutivas (obtido: %d)" % trilhas.size())
	_verificar(classes.size() == 851, "14 arquétipos + 837 classes evolutivas (obtido: %d)" % classes.size())

	var por_estagio := [0, 0, 0, 0, 0]
	for classe in classes:
		if not classe is Dictionary or str(classe.get("tipo", "")) != "evolutiva":
			continue
		por_estagio[int(classe.get("estagio", -1))] += 1
	_verificar(por_estagio == [27, 54, 108, 216, 432],
		"27 / 54 / 108 / 216 / 432 classes por estágio (obtido: %s)" % str(por_estagio))

	var esperado = {
		"humanos": ["humano_guerreiro", "humano_soldado", "humano_batedor"],
		"orcs": ["orc_bruto", "orc_xama", "orc_cacador"],
		"elfos": ["elfo_arqueiro", "elfo_arcanista", "elfo_dancarino_lamina"],
		"druidas": ["druida_curandeiro", "druida_guardiao", "druida_explorador"],
		"magos": ["mago_arcanista", "mago_encantador", "mago_combatente"],
		"anoes": ["anao_guerreiro", "anao_guardiao", "anao_artesao"],
		"sereias": ["sereia_curandeira", "sereia_encantadora", "sereia_mergulhadora"],
		"fadas": ["fada_encantadora", "fada_trovadora", "fada_exploradora"],
		"povo_lagarto": ["lagarto_cacador", "lagarto_ladino", "lagarto_explorador"]
	}
	var mapa_ok := true
	for raca_id in esperado:
		var ids := SistemaHabilidades.classes_da_raca(dados, raca_id)
		if ids.size() != 3:
			mapa_ok = false
			print("  ", raca_id, " tem ", ids.size(), " linhagens")
			continue
		for i in ids.size():
			if str(ids[i]) != str(esperado[raca_id][i]):
				mapa_ok = false
				print("  ", raca_id, " esperava ", esperado[raca_id][i], " e veio ", ids[i])
	_verificar(mapa_ok, "cada raça tem exatamente as 3 linhagens iniciais corretas")

	var batedor := SistemaHabilidades.obter_classe(dados, "humano_batedor")
	_verificar(str(batedor.get("nome", "")) == "Batedor", "humano começa como Batedor")
	_verificar(batedor.get("opcoes_evolucao", []).size() == 2, "Batedor abre 2 escolhas no nível 30")
	var arvore := SistemaHabilidades.arvore_linhagem(dados, "humano_batedor")
	_verificar(int(arvore.get("total", 0)) == 31, "linhagem tem 31 nós (obtido: %d)" % int(arvore.get("total", 0)))
	_verificar(arvore.get("niveis", []).size() == 5, "linhagem tem 5 níveis de escolha")
	var infiltrador := SistemaHabilidades.obter_classe(dados, "humano_infiltrador")
	_verificar(str(infiltrador.get("final_antigo", "")) == "humano_mestre_sombras",
		"ramo Infiltrador preserva o antigo Mestre das Sombras")
	var mestre := SistemaHabilidades.obter_classe(dados, "humano_mestre_sombras")
	_verificar(str(mestre.get("nome", "")) == "Mestre das Sombras" and int(mestre.get("estagio", -1)) == 4,
		"Mestre das Sombras é uma das 16 formas finais do ramo")

	# 1) Progressão de habilidades: 3 -> 4 -> 5 -> 6 -> 7.
	var progressao_ok := true
	var ids_ok := true
	var melhorias := [0, 1, 2, 3, 4]
	for classe in classes:
		if not classe is Dictionary or str(classe.get("tipo", "")) != "evolutiva":
			continue
		var estagio := int(classe.get("estagio", -1))
		var habilidades: Array = classe.get("habilidades", [])
		var esperado_qtd := 3 + estagio
		if habilidades.size() != esperado_qtd:
			progressao_ok = false
			print("  ", classe.get("id", ""), " tem ", habilidades.size(), " habilidades (esperado ", esperado_qtd, ")")
		var ids := _ids(habilidades)
		if ids.size() != habilidades.size():
			ids_ok = false
			print("  ", classe.get("id", ""), " tem ids repetidos")
		var melhoradas := 0
		for habilidade in habilidades:
			if habilidade is Dictionary and habilidade.has("substitui"):
				melhoradas += 1
		if estagio > 0 and melhoradas != estagio:
			progressao_ok = false
			print("  ", classe.get("id", ""), " tem ", melhoradas, " melhorias (esperado ", estagio, ")")
	_verificar(progressao_ok, "iniciais têm 3, e cada estágio soma exatamente 1 habilidade")
	_verificar(ids_ok, "todas as habilidades de cada estágio têm ids únicos")
	_verificar(melhorias.size() == 5, "cada estágio possui a sua melhoria acumulada")

	var final_batedor := SistemaHabilidades.obter_classe(dados, "humano_mestre_sombras")
	var ids_final := _ids(final_batedor.get("habilidades", []))
	_verificar(ids_final.size() == 7, "forma final tem 7 habilidades ativas")
	var achou_base_melhorada := false
	for habilidade in final_batedor.get("habilidades", []):
		if habilidade is Dictionary and str(habilidade.get("nome", "")) == "Golpe Básico II":
			achou_base_melhorada = true
	_verificar(achou_base_melhorada, "a habilidade básica racial foi melhorada no percurso")

	# 2) Escolha inicial: nível 10, somente a própria raça.
	var anao := _personagem("anoes", 9)
	var erro := SistemaHabilidades.escolher_classe(anao, dados, "anao_guerreiro")
	_verificar(not erro.is_empty() and str(anao["classe_id"]).is_empty(), "nível 9 não inicia linhagem")
	anao["nivel"] = 10
	erro = SistemaHabilidades.escolher_classe(anao, dados, "humano_guerreiro")
	_verificar(not erro.is_empty(), "anão não pode escolher linhagem humana")
	erro = SistemaHabilidades.escolher_classe(anao, dados, "anao_guerreiro")
	_verificar(erro.is_empty() and str(anao["classe_id"]) == "anao_guerreiro", "anão inicia a linhagem Guerreiro")
	_verificar(anao.get("historico_classes", []).size() == 1, "histórico registra a classe inicial")
	erro = SistemaHabilidades.escolher_classe(anao, dados, "anao_guardiao")
	_verificar(not erro.is_empty(), "a linhagem inicial não pode ser trocada")

	# 3) Níveis 30, 50, 70 e 90: duas opções em cada escolha.
	var niveis := [30, 50, 70, 90]
	var estagios_esperados := [1, 2, 3, 4]
	var forca_antes := float(anao["atributos"]["forca"])
	for i in niveis.size():
		var nivel_alvo := int(niveis[i])
		anao["nivel"] = nivel_alvo - 1
		_verificar(SistemaHabilidades.opcoes_evolucao(dados, anao).is_empty(),
			"nível %d ainda não oferece escolhas" % (nivel_alvo - 1))
		anao["nivel"] = nivel_alvo
		var opcoes := SistemaHabilidades.opcoes_evolucao(dados, anao)
		_verificar(opcoes.size() == 2, "nível %d oferece exatamente 2 escolhas" % nivel_alvo)
		var alvo := str(opcoes[0].get("id", "")) if not opcoes.is_empty() else ""
		var erro_evolucao := SistemaHabilidades.evoluir_classe(anao, dados, alvo)
		_verificar(erro_evolucao.is_empty(), "escolha do estágio %d é aceita" % (i + 2))
		_verificar(int(SistemaHabilidades.obter_classe(dados, str(anao["classe_id"])).get("estagio", -1)) == int(estagios_esperados[i]),
			"classe gravada no estágio %d" % (estagios_esperados[i] + 1))
		_verificar(float(anao["atributos"]["forca"]) > forca_antes, "estágio %d soma atributos" % (i + 2))
		forca_antes = float(anao["atributos"]["forca"])

	var caminho := SistemaHabilidades.caminho_linhagem(dados, str(anao["classe_id"]))
	_verificar(caminho.size() == 5, "caminho percorrido tem 5 classes (obtido: %d)" % caminho.size())
	_verificar(SistemaHabilidades.opcoes_evolucao(dados, anao).is_empty(), "forma final não oferece mais escolhas")
	_verificar(not SistemaHabilidades.evoluir_classe(anao, dados, "anao_guerreiro").is_empty(),
		"não é possível voltar para a raiz")
	var em_combate := SistemaHabilidades.habilidades_de_combate(anao, dados)
	_verificar(em_combate.size() == 7, "forma final leva as 7 habilidades para o combate (obtido: %d)" % em_combate.size())

	# 4) Sem classe: só a habilidade básica racial.
	var sem_classe := _personagem("anoes", 9)
	var basicas := SistemaHabilidades.habilidades_de_combate(sem_classe, dados)
	_verificar(basicas.size() == 1, "sem classe tem exatamente 1 habilidade básica (obtido: %d)" % basicas.size())
	if basicas.size() == 1:
		_verificar(str(basicas[0]["habilidade"].get("id", "")) == "anoes_basico", "a básica é a racial da raça")

	# 5) Saves antigos: ids lineares e antigos finais continuam válidos.
	var linear2 := _personagem("anoes", 30, "anao_guerreiro_2")
	var migrada2 := SistemaHabilidades.obter_classe(dados, "anao_guerreiro_2")
	_verificar(str(migrada2.get("id", "")) == "anao_machadeiro_guerra", "id linear _2 aponta para o primeiro ramo")
	var linear3 := _personagem("anoes", 90, "anao_guerreiro_3")
	var migrada3 := SistemaHabilidades.obter_classe(dados, "anao_guerreiro_3")
	_verificar(str(migrada3.get("id", "")) == "anao_senhor_forja", "id linear _3 aponta para o antigo final")
	_verificar(int(migrada3.get("estagio", -1)) == 4, "antigo final agora é uma forma final do estágio 5")

	var perdido := _personagem("anoes", 60, "classe_inexistente")
	_verificar(SistemaHabilidades.pode_escolher_classe(perdido, dados), "classe desconhecida permite recomeçar a linhagem")
	var erro_perdido := SistemaHabilidades.escolher_classe(perdido, dados, "anao_guerreiro")
	_verificar(erro_perdido.is_empty() and str(perdido["classe_id"]) == "anao_guerreiro",
		"jogador com save desconhecido escolhe uma nova linhagem")

	# 6) Painel K: seletor em cada nível e status do caminho.
	var anao_mundo := _personagem("anoes", 30, "anao_guerreiro")
	anao_mundo["raca"] = "Anões"
	anao_mundo["historico_classes"] = [{"id": "anao_guerreiro", "nome": "Guerreiro", "nivel": 10, "estagio": 0, "ramo": ""}]
	SaveSystem.salvar(anao_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	cena.call("_alternar_habilidades")
	await process_frame

	var seletor: OptionButton = cena.get("seletor_evolucao")
	var botao: Button = cena.get("botao_evoluir")
	var previa: Label = cena.get("rotulo_previa_classe")
	_verificar(seletor.visible and botao.visible, "seletor aparece no nível 30")
	_verificar(seletor.item_count == 3, "seletor tem 1 espaço + 2 escolhas (obtido: %d)" % seletor.item_count)
	var opcoes_painel := {}
	for i in range(1, seletor.item_count):
		opcoes_painel[str(seletor.get_item_metadata(i))] = true
	_verificar(opcoes_painel.has("anao_machadeiro_guerra") and opcoes_painel.has("anao_escudeiro_ferro"),
		"as 2 escolhas do anão estão no seletor")

	var indice := 1
	for i in seletor.item_count:
		if str(seletor.get_item_metadata(i)) == "anao_machadeiro_guerra":
			indice = i
	seletor.select(indice)
	cena.call("_ao_selecionar_evolucao", indice)
	_verificar(previa.visible and previa.text.contains("Machadeiro de Guerra"), "prévia mostra a escolha")
	_verificar(previa.text.contains("Estágio: 2/5"), "prévia mostra o estágio 2 de 5")
	_verificar(previa.text.contains("4 habilidades ativas"), "prévia mostra 4 habilidades ativas")
	_verificar(previa.text.contains("Próximas opções (nível 50)"), "prévia anuncia o nível 50")
	_verificar(not botao.disabled, "botão de evolução libera depois de selecionar")

	cena.call("_evoluir_classe")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "anao_machadeiro_guerra", "painel confirmou a escolha")
	_verificar(not seletor.visible and not botao.visible, "seletor some depois da escolha")
	_verificar(str(cena.rotulo_estado_classe.text).contains("estágio 2/5"), "estado mostra o estágio 2 de 5")

	cena.personagem["nivel"] = 50
	cena.call("_atualizar_habilidades")
	await process_frame
	_verificar(seletor.visible and seletor.item_count == 3, "seletor volta no nível 50")
	seletor.select(1)
	cena.call("_ao_selecionar_evolucao", 1)
	cena.call("_evoluir_classe")
	await process_frame
	_verificar(str(cena.rotulo_estado_classe.text).contains("estágio 3/5"), "estado mostra o estágio 3 de 5")

	cena.personagem["nivel"] = 70
	cena.call("_atualizar_habilidades")
	await process_frame
	seletor.select(1)
	cena.call("_ao_selecionar_evolucao", 1)
	cena.call("_evoluir_classe")
	await process_frame
	_verificar(str(cena.rotulo_estado_classe.text).contains("estágio 4/5"), "estado mostra o estágio 4 de 5")

	cena.personagem["nivel"] = 90
	cena.call("_atualizar_habilidades")
	await process_frame
	seletor.select(1)
	cena.call("_ao_selecionar_evolucao", 1)
	cena.call("_evoluir_classe")
	await process_frame
	_verificar(str(cena.rotulo_estado_classe.text).contains("Forma final"), "estado marca a forma final")
	_verificar(not seletor.visible and not botao.visible, "não há seletor na forma final")
	var salvo := SaveSystem.carregar()
	_verificar(int(SistemaHabilidades.obter_classe(dados, str(salvo.get("classe_id", ""))).get("estagio", -1)) == 4,
		"forma final foi salva no personagem")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
