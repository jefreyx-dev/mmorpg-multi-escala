# Teste do Marco 19: Treinador de Profissão.
# Cobre regras puras (nível, XP, bônus, custo e treino por ouro), a
# integração com a coleta e o fluxo na prefeitura.
extends SceneTree

const Treinador = preload("res://scripts/profession_training_system.gd")
const Profissoes = preload("res://scripts/profession_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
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


func _personagem() -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"atributos_base": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {"madeira_bruta": 3, "pocao_menor": 2},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _run() -> void:
	var dados := Profissoes.carregar_dados()

	# 1) Normalização: saves antigos ganham os dicionários de nível e XP.
	var vazio := {}
	Treinador.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Treinador.normalizar_personagem(heroi)
	_verificar(heroi.get("profissoes_nivel") is Dictionary, "save ganha profissoes_nivel")
	_verificar(heroi.get("profissoes_xp") is Dictionary, "save ganha profissoes_xp")
	_verificar(Treinador.nivel(heroi, "mineracao") == 1, "profissão começa no nível 1")
	_verificar(Treinador.xp(heroi, "mineracao") == 0, "profissão começa com 0 XP")

	# 2) Curva de XP e bônus por nível.
	_verificar(Treinador.xp_para_nivel(1) == 100, "nível 1 pede 100 XP")
	_verificar(Treinador.xp_para_nivel(2) == 150, "nível 2 pede 150 XP")
	_verificar(Treinador.xp_para_nivel(9) == 500, "nível 9 pede 500 XP")
	_verificar(Treinador.xp_para_nivel(10) == 0, "nível máximo não pede XP")
	_verificar(is_equal_approx(Treinador.multiplicador_nivel(heroi, "mineracao"), 1.0),
		"nível 1 não muda a coleta")
	heroi["profissoes_nivel"] = {"mineracao": 5}
	_verificar(is_equal_approx(Treinador.multiplicador_nivel(heroi, "mineracao"), 1.20),
		"nível 5 dá +20% de coleta")
	_verificar(is_equal_approx(Treinador.bonus_achado(heroi, "mineracao"), 0.02),
		"nível 5 dá +2 pontos percentuais de achado")

	# 3) adicionar_xp sobe de nível e carrega o excedente.
	heroi["profissoes_nivel"] = {}
	heroi["profissoes_xp"] = {}
	var subiu := Treinador.adicionar_xp(heroi, "mineracao", 100)
	_verificar(bool(subiu.get("subiu", false)), "100 XP sobe do nível 1 para o 2")
	_verificar(Treinador.nivel(heroi, "mineracao") == 2, "nível foi para 2")
	_verificar(Treinador.xp(heroi, "mineracao") == 0, "XP zerou ao subir de nível")
	Treinador.adicionar_xp(heroi, "mineracao", 60)
	_verificar(Treinador.nivel(heroi, "mineracao") == 2, "60 XP ainda não sobe do nível 2")
	_verificar(Treinador.xp(heroi, "mineracao") == 60, "XP parcial fica guardado")
	var salto := Treinador.adicionar_xp(heroi, "mineracao", 200)
	_verificar(Treinador.nivel(heroi, "mineracao") == 3, "excedente sobe para o nível 3")
	_verificar(Treinador.xp(heroi, "mineracao") == 110, "excedente de XP é preservado")
	_verificar(bool(salto.get("subiu", false)), "salto de XP informa que subiu")

	# 4) Teto do nível 10.
	heroi["profissoes_nivel"] = {"mineracao": 9}
	heroi["profissoes_xp"] = {"mineracao": 0}
	Treinador.adicionar_xp(heroi, "mineracao", 100000)
	_verificar(Treinador.nivel(heroi, "mineracao") == 10, "XP enorme para no nível 10")
	_verificar(Treinador.xp(heroi, "mineracao") == 0, "nível máximo não acumula XP")

	# 5) Custo e XP do treino.
	_verificar(Treinador.custo_treino(1) == 50, "treino no nível 1 custa 50 de ouro")
	_verificar(Treinador.custo_treino(5) == 150, "treino no nível 5 custa 150 de ouro")
	_verificar(Treinador.xp_treino(1) == 75, "treino no nível 1 rende 75 XP")

	# 6) Treinar: cobra ouro, rende XP e sobe de nível.
	var aluno := _personagem()
	aluno["ouro"] = 200
	Treinador.normalizar_personagem(aluno)
	var treino1 := Treinador.treinar(aluno, "mineracao", dados)
	_verificar(bool(treino1.get("ok", false)), "treino com ouro funciona")
	_verificar(int(aluno.get("ouro", 0)) == 150, "treino desconta 50 de ouro")
	_verificar(Treinador.xp(aluno, "mineracao") == 75, "treino rende 75 XP")
	var treino2 := Treinador.treinar(aluno, "mineracao", dados)
	_verificar(bool(treino2.get("ok", false)), "segundo treino funciona")
	_verificar(int(aluno.get("ouro", 0)) == 100, "segundo treino desconta mais 50")
	_verificar(Treinador.nivel(aluno, "mineracao") == 2, "dois treinos sobem para o nível 2")
	_verificar(bool(treino2.get("subiu", false)), "segundo treino informa a subida")

	# 7) Ouro insuficiente e nível máximo não cobram.
	var pobre := _personagem()
	pobre["ouro"] = 10
	Treinador.normalizar_personagem(pobre)
	var sem_ouro := Treinador.treinar(pobre, "mineracao", dados)
	_verificar(not bool(sem_ouro.get("ok", true)), "treino sem ouro falha")
	_verificar(int(pobre.get("ouro", 0)) == 10, "treino sem ouro não cobra")
	_verificar(Treinador.xp(pobre, "mineracao") == 0, "treino sem ouro não rende XP")

	var mestre := _personagem()
	mestre["ouro"] = 9999
	mestre["profissoes_nivel"] = {"mineracao": 10}
	Treinador.normalizar_personagem(mestre)
	var no_teto := Treinador.treinar(mestre, "mineracao", dados)
	_verificar(not bool(no_teto.get("ok", true)), "treino no nível máximo falha")
	_verificar(int(mestre.get("ouro", 0)) == 9999, "nível máximo não cobra ouro")

	# 8) Integração com a coleta: nível aumenta quantidade e chance de achado.
	var base := _personagem()
	base["profissoes_nivel"] = {}
	var nivel5 := _personagem()
	nivel5["profissoes_nivel"] = {"mineracao": 5}
	var mult_base := Profissoes.multiplicador_coleta(base, dados, "mineracao")
	var mult_nivel5 := Profissoes.multiplicador_coleta(nivel5, dados, "mineracao")
	_verificar(is_equal_approx(mult_nivel5, mult_base * 1.20),
		"nível 5 multiplica a coleta por 1.20")
	var chance_base := Profissoes.chance_achado(base, dados, "mineracao")
	var chance_nivel5 := Profissoes.chance_achado(nivel5, dados, "mineracao")
	_verificar(is_equal_approx(chance_nivel5, chance_base + 0.02),
		"nível 5 soma 2 pontos percentuais na chance de achado")

	# 9) Mundo: prefeitura abre o treinador, treina, salva e volta.
	var heroi_mundo := _personagem()
	heroi_mundo["ouro"] = 200
	SaveSystem.salvar(heroi_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var cidade: Node = null
	for entrada in cena.get("cidades_mundo"):
		if is_instance_valid(entrada):
			cidade = entrada
			break
	_verificar(cidade != null, "cidade foi criada no mundo")
	if cidade == null:
		cena.queue_free()
		await process_frame
		quit(1)
		return

	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)
	cena.jogador_atual.position = cidade.global_position + Vector3(2.2, 0.0, 0.0)
	await process_frame
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(cena.painel_cidade.visible, "E abre a prefeitura")
	_verificar(cena.botao_treinador != null and cena.botao_treinador.visible,
		"prefeitura mostra o botão do treinador")
	_verificar(str(cena.rotulo_cidade.text).contains("Treinador de Profissão"),
		"texto da prefeitura lista o treinador")
	_verificar(not str(cena.rotulo_cidade.text).contains("profissões do povo daqui (em breve)"),
		"treinador não aparece mais como em breve")

	cena.call("_abrir_treinador")
	await process_frame
	_verificar(bool(cena.get("_treinador_aberto")), "treinador fica marcado como aberto")
	_verificar(cena.painel_treinador.visible, "painel do treinador aparece")
	_verificar(not cena.painel_cidade.visible, "prefeitura some com o treinador aberto")
	_verificar(str(cena.rotulo_treinador_info.text).contains("Ouro: 200"),
		"treinador mostra o saldo")
	_verificar(str(cena.rotulo_treinador_info.text).contains("Povo da cidade"),
		"treinador mostra o povo da cidade")
	_verificar(cena.lista_treinador.get_child_count() > 0, "treinador lista profissões")

	cena.call("_ao_treinar", "mineracao")
	await process_frame
	_verificar(int(cena.personagem.get("ouro", 0)) == 150, "treino pelo painel desconta o ouro")
	_verificar(Treinador.xp(cena.personagem, "mineracao") == 75, "treino pelo painel rende XP")
	_verificar(str(cena.rotulo_treinador_aviso.text).contains("Treinou"),
		"painel avisa o treino")
	_verificar(int(SaveSystem.carregar().get("ouro", -1)) == 150,
		"save grava o ouro após o treino")
	var salvo := SaveSystem.carregar()
	_verificar(salvo.get("profissoes_xp") is Dictionary
		and int(salvo.get("profissoes_xp", {}).get("mineracao", 0)) == 75,
		"save grava o XP da profissão")

	# 10) Coletar no mundo também rende XP de profissão.
	var no: Node = null
	for entrada in cena.get("nos_farm"):
		if is_instance_valid(entrada) and str(entrada.get("profissao_id")) == "mineracao":
			no = entrada
			break
	_verificar(no != null, "há um nó de mineração no mundo")
	if no != null:
		var xp_antes := Treinador.xp(cena.personagem, "mineracao")
		cena.call("_coletar_no", no)
		await process_frame
		_verificar(Treinador.xp(cena.personagem, "mineracao") == xp_antes + Treinador.XP_BASE_COLETA,
			"coletar rende XP de profissão")

	# 11) E fecha o treinador e volta à prefeitura, sem fechar a cidade.
	cena.call("_unhandled_input", _tecla_e())
	await process_frame
	_verificar(not bool(cena.get("_treinador_aberto")), "E fecha o treinador")
	_verificar(not cena.painel_treinador.visible, "painel do treinador some com E")
	_verificar(cena.painel_cidade.visible, "E devolve o jogador à prefeitura")
	_verificar(bool(cena.get("_cidade_aberta")), "cidade continua aberta depois do treinador")

	cena.call("_unhandled_input", _tecla_e())
	await process_frame
	_verificar(not bool(cena.get("_cidade_aberta")), "segundo E fecha a prefeitura")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)


func _tecla_e() -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = KEY_E
	evento.pressed = true
	return evento
