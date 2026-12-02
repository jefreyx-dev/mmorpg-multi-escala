# Teste do Marco 14 revisado: árvore ramificada (10 -> 2 ramos no 30 -> final no 60).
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
		"mobs_respawn": {}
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
	_verificar(classes.size() == 149, "14 arquétipos + 135 classes evolutivas (obtido: %d)" % classes.size())

	var iniciais := 0
	var ramos := 0
	var finais := 0
	for classe in classes:
		if not classe is Dictionary or str(classe.get("tipo", "")) != "evolutiva":
			continue
		match int(classe.get("estagio", -1)):
			0: iniciais += 1
			1: ramos += 1
			2: finais += 1
	_verificar(iniciais == 27 and ramos == 54 and finais == 54,
		"27 iniciais, 54 ramos e 54 finais (obtido: %d/%d/%d)" % [iniciais, ramos, finais])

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

	var humano := SistemaHabilidades.obter_classe(dados, "humano_guerreiro")
	_verificar(str(humano.get("nome", "")) == "Guerreiro", "humano começa como Guerreiro")
	var ramos_humano: Array = humano.get("opcoes_evolucao", [])
	_verificar(ramos_humano.size() == 2, "Guerreiro abre 2 ramos no nível 30")
	_verificar(SistemaHabilidades.obter_classe(dados, str(ramos_humano[0])).get("nome", "") == "Lanceiro",
		"primeiro ramo humano é Lanceiro")
	_verificar(SistemaHabilidades.obter_classe(dados, str(ramos_humano[1])).get("nome", "") == "Guardião de Linha",
		"segundo ramo humano é Guardião de Linha")
	var final_lanceiro := SistemaHabilidades.obter_classe(dados, "humano_lord_guerra")
	_verificar(str(final_lanceiro.get("nome", "")) == "Lord da Guerra", "Lanceiro fecha em Lord da Guerra")

	# 1) Progressão de habilidades: 4 -> 6 -> 9, sem versões fracas no final.
	var progressao_ok := true
	var final_ok := true
	for classe in classes:
		if not classe is Dictionary or str(classe.get("tipo", "")) != "evolutiva":
			continue
		var estagio := int(classe.get("estagio", -1))
		var habilidades: Array = classe.get("habilidades", [])
		if estagio == 0 and habilidades.size() != 4:
			progressao_ok = false
			print("  inicial ", classe.get("id", ""), " tem ", habilidades.size(), " habilidades")
		elif estagio == 1 and habilidades.size() != 6:
			progressao_ok = false
			print("  ramo ", classe.get("id", ""), " tem ", habilidades.size(), " habilidades")
		elif estagio == 2:
			if habilidades.size() != 9:
				progressao_ok = false
				print("  final ", classe.get("id", ""), " tem ", habilidades.size(), " habilidades")
			var ids_final := _ids(habilidades)
			if ids_final.size() != 9:
				final_ok = false
			var linhagem := str(classe.get("linhagem", ""))
			var inicial := SistemaHabilidades._classe_da_linhagem(dados, linhagem, 0)
			for antiga in inicial.get("habilidades", []):
				if ids_final.has(str(antiga.get("id", ""))):
					final_ok = false
					print("  ", classe.get("id", ""), " ainda usa ", antiga.get("id", ""))
	_verificar(progressao_ok, "iniciais têm 4, ramos têm 6 e finais têm 9 habilidades")
	_verificar(final_ok, "as 9 habilidades finais são únicas e nenhuma versão base continua ativa")

	var cura_final := SistemaHabilidades.obter_classe(dados, "druida_hierofante")
	var ids_cura := _ids(cura_final.get("habilidades", []))
	_verificar(ids_cura.size() == 9, "Hierofante tem 9 habilidades ativas")
	_verificar(not ids_cura.has("cur_cura_maior") and not ids_cura.has("cur_ressurreicao_rapida"),
		"curas fracas do Curandeiro foram substituídas no Hierofante")
	var achou_cura_ancestral := false
	for habilidade in cura_final.get("habilidades", []):
		if str(habilidade.get("nome", "")).contains("Cura Ancestral"):
			achou_cura_ancestral = true
	_verificar(achou_cura_ancestral, "Hierofante recebe Cura Ancestral")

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

	# 3) Nível 30: 2 opções, escolha manual e bônus.
	anao["nivel"] = 29
	_verificar(SistemaHabilidades.opcoes_evolucao(dados, anao).is_empty(), "nível 29 ainda não oferece ramos")
	anao["nivel"] = 30
	var opcoes := SistemaHabilidades.opcoes_evolucao(dados, anao)
	_verificar(opcoes.size() == 2, "nível 30 oferece exatamente 2 ramos")
	_verificar(SistemaHabilidades.evoluir_se_possivel(anao, dados).is_empty(),
		"nível 30 não evolui sozinho: exige escolha")
	var forca_antes := float(anao["atributos"]["forca"])
	erro = SistemaHabilidades.evoluir_classe(anao, dados, "anao_escudeiro_ferro")
	_verificar(erro.is_empty() and str(anao["classe_id"]) == "anao_escudeiro_ferro",
		"escolha do ramo Escudeiro de Ferro é aceita")
	_verificar(is_equal_approx(float(anao["atributos"]["forca"]), forca_antes + 2.0),
		"ramo soma +2 de Força")
	_verificar(anao.get("historico_classes", []).size() == 2, "histórico registra o ramo escolhido")
	erro = SistemaHabilidades.evoluir_classe(anao, dados, "anao_machadeiro_guerra")
	_verificar(not erro.is_empty(), "não é possível trocar o ramo depois da escolha")

	# 4) Nível 60: forma final automática e bônus.
	anao["nivel"] = 60
	_verificar(not SistemaHabilidades.proxima_evolucao(dados, anao).is_empty(), "nível 60 libera a forma final")
	var nomes := SistemaHabilidades.evoluir_se_possivel(anao, dados)
	_verificar(nomes.size() == 1 and str(nomes[0]) == "Guardião do Martelo", "evoluiu para Guardião do Martelo")
	_verificar(str(anao["classe_id"]) == "anao_guardiao_martelo", "classe gravada na forma final")
	_verificar(SistemaHabilidades.proxima_evolucao(dados, anao).is_empty(), "não existe evolução depois do nível 60")
	_verificar(anao.get("historico_classes", []).size() == 3, "histórico tem inicial, ramo e final")
	var em_combate := SistemaHabilidades.habilidades_de_combate(anao, dados)
	_verificar(em_combate.size() >= 9, "forma final leva as 9 habilidades para o combate")

	# 5) Saves antigos: classe de arquétipo preservada e ids lineares migrados.
	var antigo := _personagem("anoes", 12, "guerreiro")
	_verificar(not SistemaHabilidades.obter_classe(dados, "guerreiro").is_empty(), "classe antiga ainda existe")
	_verificar(SistemaHabilidades.evoluir_se_possivel(antigo, dados).is_empty(), "classe antiga sem trilha não evolui à força")
	_verificar(str(antigo["classe_id"]) == "guerreiro", "classe antiga preservada")

	var linear := _personagem("anoes", 60, "anao_guerreiro_2")
	var migrada := SistemaHabilidades.obter_classe(dados, "anao_guerreiro_2")
	_verificar(str(migrada.get("id", "")) == "anao_machadeiro_guerra", "id linear antigo aponta para o primeiro ramo")
	var nomes_linear := SistemaHabilidades.evoluir_se_possivel(linear, dados)
	_verificar(nomes_linear.size() == 1 and str(linear["classe_id"]) == "anao_senhor_forja",
		"save linear no nível 60 evolui para a forma final")

	var perdido := _personagem("anoes", 60, "classe_inexistente")
	_verificar(SistemaHabilidades.pode_escolher_classe(perdido, dados), "classe desconhecida permite recomeçar a linhagem")
	var erro_perdido := SistemaHabilidades.escolher_classe(perdido, dados, "anao_guerreiro")
	_verificar(erro_perdido.is_empty() and str(perdido["classe_id"]) == "anao_guerreiro",
		"jogador com save desconhecido escolhe uma nova linhagem")

	# 6) Painel K: seletor de ramo no nível 30 e status do caminho.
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
	_verificar(seletor.visible and botao.visible, "seletor de ramo aparece no nível 30")
	_verificar(seletor.item_count == 3, "seletor tem 1 espaço + 2 ramos (obtido: %d)" % seletor.item_count)
	var opcoes_painel := {}
	for i in range(1, seletor.item_count):
		opcoes_painel[str(seletor.get_item_metadata(i))] = true
	_verificar(opcoes_painel.has("anao_machadeiro_guerra") and opcoes_painel.has("anao_escudeiro_ferro"),
		"os 2 ramos do anão estão no seletor")

	var indice := 1
	for i in seletor.item_count:
		if str(seletor.get_item_metadata(i)) == "anao_machadeiro_guerra":
			indice = i
	seletor.select(indice)
	cena.call("_ao_selecionar_evolucao", indice)
	_verificar(previa.visible and previa.text.contains("Machadeiro de Guerra"), "prévia mostra o ramo escolhido")
	_verificar(previa.text.contains("Foco: Dano") and previa.text.contains("6 habilidades ativas"),
		"prévia mostra foco e 6 habilidades ativas")
	_verificar(previa.text.contains("Senhor da Forja"), "prévia mostra a forma final do ramo")
	_verificar(not botao.disabled, "botão de evolução libera depois de selecionar")

	cena.call("_evoluir_classe")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "anao_machadeiro_guerra", "painel confirmou o ramo")
	_verificar(not seletor.visible and not botao.visible, "seletor de ramo some depois da escolha")
	_verificar(str(cena.rotulo_estado_classe.text).contains("estágio 2/3"), "estado mostra o estágio 2 de 3")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Senhor da Forja"), "estado anuncia a forma final")

	cena.personagem["nivel"] = 60
	cena.call("_verificar_evolucao_classe", false)
	cena.call("_atualizar_habilidades")
	await process_frame
	_verificar(str(cena.personagem["classe_id"]) == "anao_senhor_forja", "Main evoluiu para a forma final no nível 60")
	_verificar(str(cena.rotulo_estado_classe.text).contains("Forma final da linhagem"), "estado marca a forma final")
	var salvo := SaveSystem.carregar()
	_verificar(str(salvo.get("classe_id", "")) == "anao_senhor_forja", "evolução foi salva no personagem")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
