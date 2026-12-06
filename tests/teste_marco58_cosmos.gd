# Teste dos Marcos 58–60: cosmos medieval.
# Cobre dados, planeta inicial, biomas, criação, terraformação, semeadura,
# destruição protegida, ciclo de fé/população, textos, persistência e o painel
# do Observatório de Aether integrado ao mapa de constelações.
extends SceneTree

const Cosmos = preload("res://scripts/cosmos_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Nave = preload("res://scripts/ship_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")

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


func _personagem() -> Dictionary:
	return {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 30.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 30.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 2000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
		"ascensao": {
			"concluida": true, "raca_id": "elfos",
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		},
		"deus": true,
	}


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_normalizacao()
	_testar_biomas()
	_testar_criacao()
	_testar_terraformacao()
	_testar_ciclo()
	_testar_destruicao()
	_testar_textos()
	_testar_persistencia()
	await _testar_painel()
	await _testar_mapa()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Cosmos.carregar_dados()
	_verificar(not dados.is_empty(), "os dados do cosmos carregam")
	_verificar(Cosmos.regra(dados, "planetas_max", 0.0) == 9.0,
		"o observatório governa até nove planetas")
	_verificar(Cosmos.regra(dados, "custo_criar_fe", 0.0) > 0.0,
		"criar planeta custa fé")
	_verificar(Cosmos.regra(dados, "custo_criar_ouro", 0.0) > 0.0,
		"criar planeta custa ouro")
	_verificar(dados.get("biomas", []).size() >= 5, "há pelo menos cinco biomas")


func _testar_normalizacao() -> void:
	var heroi := _personagem()
	Cosmos.normalizar_personagem(heroi, Cosmos.carregar_dados())
	var estado := Cosmos.estado(heroi)
	_verificar(float(estado.get("fe", 0.0)) > 0.0, "o cosmos começa com fé")
	_verificar(Cosmos.planetas(heroi).size() == 1, "o planeta da Fase 1 vira o primeiro planeta")
	var inicial: Dictionary = Cosmos.planetas(heroi)[0]
	_verificar(str(inicial.get("nome", "")) == "Vale de Aether",
		"o planeta inicial preserva o nome do save")
	_verificar(str(inicial.get("origem", "")) == "inicial",
		"o planeta inicial tem origem protegida")
	_verificar(str(inicial.get("bioma", "")) != "", "o planeta inicial tem bioma")


func _testar_biomas() -> void:
	var dados := Cosmos.carregar_dados()
	_verificar(str(Cosmos.bioma_para(-10.0, 30.0, 10.0, dados).get("id", "")) == "tundra",
		"frio intenso vira tundra")
	_verificar(str(Cosmos.bioma_para(38.0, 10.0, 5.0, dados).get("id", "")) == "deserto",
		"calor seco vira deserto")
	_verificar(str(Cosmos.bioma_para(18.0, 85.0, 20.0, dados).get("id", "")) == "pantano",
		"umidade alta vira pântano")
	_verificar(str(Cosmos.bioma_para(18.0, 55.0, 60.0, dados).get("id", "")) == "floresta",
		"vida e umidade criam floresta")
	_verificar(str(Cosmos.bioma_para(18.0, 40.0, 0.0, dados).get("id", "")) == "planicie",
		"o caso padrão é planície")


func _testar_criacao() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	var ouro_antes := Mercado.ouro(heroi)
	var fe_antes := float(Cosmos.estado(heroi).get("fe", 0.0))
	var resultado := Cosmos.criar_planeta(heroi, "Nova Aurora", 1000.0, dados)
	_verificar(bool(resultado.get("ok", false)), "o observatório cria um planeta")
	_verificar(Cosmos.planetas(heroi).size() == 2, "o novo planeta entra na lista")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "criar planeta gasta ouro")
	_verificar(float(Cosmos.estado(heroi).get("fe", 0.0)) < fe_antes, "criar planeta gasta fé")
	_verificar(LogSystem.registros_por_categoria(heroi, "cosmos").size() >= 1,
		"a criação é registrada na Sala de Log")

	var sem_fe := _personagem()
	Cosmos.normalizar_personagem(sem_fe, dados)
	var estado_sem := Cosmos.estado(sem_fe)
	estado_sem["fe"] = 0.0
	sem_fe["cosmos"] = estado_sem
	var bloqueado := Cosmos.criar_planeta(sem_fe, "Sem Fé", 1001.0, dados)
	_verificar(not bool(bloqueado.get("ok", true)), "sem fé o planeta não é criado")

	var sem_ouro := _personagem()
	sem_ouro["ouro"] = 0
	Cosmos.normalizar_personagem(sem_ouro, dados)
	var bloqueado_ouro := Cosmos.criar_planeta(sem_ouro, "Sem Ouro", 1002.0, dados)
	_verificar(not bool(bloqueado_ouro.get("ok", true)), "sem ouro o planeta não é criado")


func _testar_terraformacao() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	var planeta: Dictionary = Cosmos.planetas(heroi)[0]
	var id := str(planeta.get("id", ""))
	planeta["temperatura"] = 18.0
	planeta["umidade"] = 50.0
	planeta["vida"] = 50.0
	var resultado := Cosmos.terraformar(heroi, id, {"temperatura": 20.0, "umidade": 10.0}, dados)
	_verificar(bool(resultado.get("ok", false)), "terraformar é permitido")
	var atualizado := Cosmos.planeta_por_id(heroi, id)
	_verificar(is_equal_approx(float(atualizado.get("temperatura", 0.0)), 38.0),
		"a temperatura sobe pelo ajuste")
	_verificar(is_equal_approx(float(atualizado.get("umidade", 0.0)), 60.0),
		"a umidade sobe pelo ajuste")
	_verificar(str(atualizado.get("bioma", "")) != "", "o bioma é recalculado")

	var sem_fe := _personagem()
	Cosmos.normalizar_personagem(sem_fe, dados)
	var estado_sem := Cosmos.estado(sem_fe)
	estado_sem["fe"] = 0.0
	sem_fe["cosmos"] = estado_sem
	var bloqueado := Cosmos.terraformar(sem_fe, id, {"temperatura": 10.0}, dados)
	_verificar(not bool(bloqueado.get("ok", true)), "sem fé não há terraformação")


func _testar_ciclo() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	var planeta: Dictionary = Cosmos.planetas(heroi)[0]
	planeta["vida"] = 60.0
	planeta["populacao"] = 100.0
	var estado := Cosmos.estado(heroi)
	estado["ultima_atualizacao"] = 1000.0
	heroi["cosmos"] = estado
	var fe_antes := float(Cosmos.estado(heroi).get("fe", 0.0))
	var ciclo := Cosmos.atualizar(heroi, 1000.0 + 3600.0, dados)
	_verificar(bool(ciclo.get("ok", false)), "o ciclo horário do cosmos roda")
	_verificar(float(Cosmos.estado(heroi).get("fe", 0.0)) > fe_antes,
		"planetas vivos geram fé no ciclo")
	var populacao := float(Cosmos.planeta_por_id(heroi, str(planeta.get("id", ""))).get("populacao", 0.0))
	_verificar(populacao > 100.0, "a população cresce com vida")
	var sem_tempo := Cosmos.atualizar(heroi, 1000.0 + 3600.0, dados)
	_verificar(not bool(sem_tempo.get("ok", true)), "sem tempo decorrido não há novo ciclo")


func _testar_destruicao() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	var inicial: Dictionary = Cosmos.planetas(heroi)[0]
	var protegido := Cosmos.destruir_planeta(heroi, str(inicial.get("id", "")), dados)
	_verificar(not bool(protegido.get("ok", true)), "o planeta inicial é protegido")

	Cosmos.criar_planeta(heroi, "Cinza", 2000.0, dados)
	var novo: Dictionary = Cosmos.planetas(heroi)[1]
	var desfeito := Cosmos.destruir_planeta(heroi, str(novo.get("id", "")), dados)
	_verificar(bool(desfeito.get("ok", false)), "um planeta criado pode ser desfeito")
	_verificar(bool(Cosmos.planeta_por_id(heroi, str(novo.get("id", ""))).get("destruido", false)),
		"o planeta desfeito fica marcado")
	_verificar(Cosmos.planetas_vivos(heroi).size() == 1, "o último planeta vivo permanece")


func _testar_textos() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	var texto := Cosmos.texto_painel(heroi, dados)
	_verificar(texto.contains("Observatório de Aether"), "o texto mostra o observatório")
	_verificar(texto.contains("Vale de Aether"), "o texto lista o planeta inicial")
	_verificar(texto.contains("Fé:"), "o texto mostra a fé")
	var recursos := Cosmos.recursos_texto(heroi, dados)
	_verificar(recursos.contains("Ouro:"), "o texto de recursos mostra o ouro")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	Cosmos.criar_planeta(heroi, "Persistente", 3000.0, dados)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Cosmos.normalizar_personagem(salvo, dados)
	_verificar(Cosmos.planetas(salvo).size() == 2, "o save guarda os planetas do cosmos")
	var achou := false
	for planeta in Cosmos.planetas(salvo):
		if str(planeta.get("nome", "")) == "Persistente":
			achou = true
	_verificar(achou, "o planeta criado sobrevive ao save")
	_limpar_save()


func _testar_painel() -> void:
	var heroi := _personagem()
	var dados := Cosmos.carregar_dados()
	Cosmos.normalizar_personagem(heroi, dados)
	Cosmos.criar_planeta(heroi, "Aurora Menor", 4000.0, dados)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/CosmosManagement.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var lista: VBoxContainer = cena.get("lista_planetas") as VBoxContainer
	_verificar(lista != null, "o observatório cria a lista de planetas")
	_verificar(lista != null and lista.get_child_count() == 2,
		"o observatório mostra os dois planetas")
	var recursos: Label = cena.get("rotulo_recursos") as Label
	_verificar(recursos != null and recursos.text.contains("Fé:"),
		"o observatório mostra os recursos")
	var criar: Button = cena.get("botao_criar") as Button
	_verificar(criar != null and not criar.disabled,
		"o botão de criar planeta está disponível")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _testar_mapa() -> void:
	var heroi := _personagem()
	Nave.normalizar_personagem(heroi)
	heroi["nave"]["nucleo_alcancado"] = true
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/GalaxyMap.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var botao: Button = cena.get("_botao_observatorio") as Button
	_verificar(botao != null, "o mapa de constelações cria o botão do observatório")
	_verificar(botao != null and not botao.disabled,
		"o observatório está acessível na Fase 3")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
