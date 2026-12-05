# Teste do Marco 16: cidade com NPCs, diálogos, missões e negociação.
# Cobre as regras puras (aceitar, progresso, entrega, recompensas, abates e
# desconto por Carisma), o painel do NPC, o HUD e a persistência no save.
extends SceneTree

const NPCSystem = preload("res://scripts/npc_system.gd")
const Missoes = preload("res://scripts/quest_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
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


func _personagem(carisma: float = 10.0) -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {
			"forca": 15, "destreza": 8, "inteligencia": 8,
			"vitalidade": 16, "sabedoria": 8, "carisma": carisma
		},
		"atributos_base": {
			"forca": 15, "destreza": 8, "inteligencia": 8,
			"vitalidade": 16, "sabedoria": 8, "carisma": carisma
		},
		"multiplicadores": {
			"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0,
			"vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0
		},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [],
		"inventario": {
			"madeira_bruta": 5, "peixe_pequeno": 3,
			"couro_bruto": 3, "minerio_ferro": 4
		},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _run() -> void:
	var dados_npcs := NPCSystem.carregar_dados()
	var dados_missoes := Missoes.carregar_dados()
	var catalogo := Inventario.carregar_catalogo()

	# 1) Dados da cidade.
	var npcs: Array = dados_npcs.get("npcs", [])
	var missoes: Array = dados_missoes.get("missoes", [])
	_verificar(npcs.size() == 4, "catálogo tem os 4 NPCs da cidade")
	_verificar(missoes.size() == 5, "catálogo tem as 5 missões")
	_verificar(NPCSystem.da_cidade(dados_npcs, "cidade_vale").size() == 4,
		"os 4 NPCs pertencem à cidade inicial")
	var prefeito := NPCSystem.obter(dados_npcs, "prefeito_valdo")
	_verificar(str(prefeito.get("cargo", "")) == "Prefeito", "prefeito tem cargo e diálogo")
	_verificar(not str(prefeito.get("saudacao", "")).is_empty(), "prefeito tem saudação")

	# 2) Normalização das missões.
	var vazio := {}
	Missoes.normalizar_personagem(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Missoes.normalizar_personagem(heroi)
	_verificar(heroi.get("missoes") is Dictionary, "save ganha o dicionário de missões")
	_verificar(heroi["missoes"].get("ativas") is Dictionary, "save ganha as missões ativas")
	_verificar(heroi["missoes"].get("concluidas") is Dictionary, "save ganha as concluídas")
	_verificar(heroi["missoes"].get("abates") is Dictionary, "save ganha os abates")

	# 3) Missão de coletar: aceitar, progresso, entrega e recompensa.
	_verificar(Missoes.estado(heroi, dados_missoes, "coletar_madeira") == "disponivel",
		"missão de coletar começa disponível")
	var ouro_antes := Mercado.ouro(heroi)
	var gloria_antes := Gloria.gloria(heroi)
	var xp_antes := int(heroi.get("xp_total", 0))
	var aceite := Missoes.aceitar(heroi, dados_missoes, "coletar_madeira")
	_verificar(bool(aceite.get("ok", false)), "aceitar missão de coletar funciona")
	_verificar(Missoes.estado(heroi, dados_missoes, "coletar_madeira") == "pronta",
		"com 5 madeiras a missão já está pronta")
	var missao_madeira := Missoes.obter(dados_missoes, "coletar_madeira")
	_verificar(Missoes.progresso(heroi, missao_madeira) == 5, "progresso conta os 5 itens")
	var entrega := Missoes.entregar(heroi, dados_missoes, "coletar_madeira", catalogo)
	_verificar(bool(entrega.get("ok", false)), "entregar missão de coletar funciona")
	_verificar(int(heroi["inventario"].get("madeira_bruta", 0)) == 0,
		"entrega consome as 5 madeiras")
	_verificar(Mercado.ouro(heroi) == ouro_antes + 60, "missão paga 60 de ouro")
	_verificar(Gloria.gloria(heroi) == gloria_antes + 1, "missão paga 1 de Glória")
	_verificar(int(heroi.get("xp_total", 0)) > xp_antes, "missão paga XP")
	_verificar(Missoes.estado(heroi, dados_missoes, "coletar_madeira") == "concluida",
		"missão não repetível fica concluída")

	# 4) Missão repetível de entregar.
	_verificar(Missoes.aceitar(heroi, dados_missoes, "entregar_peixe").get("ok", false),
		"aceitar missão repetível funciona")
	_verificar(Missoes.entregar(heroi, dados_missoes, "entregar_peixe", catalogo).get("ok", false),
		"entregar missão repetível funciona")
	_verificar(Missoes.estado(heroi, dados_missoes, "entregar_peixe") == "disponivel",
		"missão repetível volta a ficar disponível")
	Inventario.adicionar_item(heroi, "peixe_pequeno", 3, catalogo)
	_verificar(Missoes.aceitar(heroi, dados_missoes, "entregar_peixe").get("ok", false),
		"missão repetível pode ser aceita de novo")
	_verificar(Missoes.entregar(heroi, dados_missoes, "entregar_peixe", catalogo).get("ok", false),
		"segunda entrega repetível funciona")

	# 5) Missão de abate: conta vitórias desde o aceite.
	var cacador := _personagem()
	Missoes.normalizar_personagem(cacador)
	_verificar(Missoes.aceitar(cacador, dados_missoes, "derrotar_javalis").get("ok", false),
		"aceitar missão de abate funciona")
	var missao_javali := Missoes.obter(dados_missoes, "derrotar_javalis")
	Missoes.registrar_abate(cacador, "javali_selvagem")
	Missoes.registrar_abate(cacador, "javali_selvagem")
	_verificar(Missoes.progresso(cacador, missao_javali) == 2, "dois abates contam")
	_verificar(Missoes.estado(cacador, dados_missoes, "derrotar_javalis") == "ativa",
		"com dois abates a missão continua ativa")
	Missoes.registrar_abate(cacador, "javali_selvagem")
	_verificar(Missoes.estado(cacador, dados_missoes, "derrotar_javalis") == "pronta",
		"com três abates a missão fica pronta")
	_verificar(Missoes.entregar(cacador, dados_missoes, "derrotar_javalis", catalogo).get("ok", false),
		"entregar missão de abate funciona")
	_verificar(Missoes.estado(cacador, dados_missoes, "derrotar_javalis") == "concluida",
		"missão de abate fica concluída")

	# 6) Negociação por Carisma.
	var carismatico := _personagem(10.0)
	_verificar(is_equal_approx(Mercado.desconto_negociacao(carismatico), 0.10),
		"Carisma 10 dá 10% de desconto")
	var pocao := Inventario.buscar_item(catalogo, "pocao_menor")
	_verificar(Mercado.preco_compra(pocao) == 25, "preço base da poção é 25")
	_verificar(Mercado.preco_compra_negociado(pocao, carismatico) == 22,
		"com 10% de desconto a poção custa 22")
	var carisma_alto := _personagem(40.0)
	_verificar(is_equal_approx(Mercado.desconto_negociacao(carisma_alto), 0.25),
		"desconto máximo é 25%")
	var sem_carisma := _personagem(0.0)
	_verificar(is_equal_approx(Mercado.desconto_negociacao(sem_carisma), 0.0),
		"sem Carisma não há desconto")
	carismatico["ouro"] = 100
	var compra := Mercado.comprar(carismatico, "pocao_menor", catalogo, 1, true)
	_verificar(bool(compra.get("ok", false)), "compra negociada funciona")
	_verificar(int(carismatico.get("ouro", 0)) == 78, "compra negociada desconta 22")

	# 7) O encontro do mundo leva o mob_id para o combate.
	var dados_mobs := MobSystem.carregar_mobs()
	var mobs: Array = dados_mobs.get("mobs", [])
	var config := MobSystem.config_encontro(mobs[0], "spawn_teste", "res://scenes/Main.tscn")
	_verificar(str(config.get("mob_id", "")) == "javali_selvagem",
		"config do encontro inclui o mob_id para as missões de abate")

	# 8) Save persiste o estado das missões.
	heroi["ouro"] = 321
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	_verificar(salvo.get("missoes") is Dictionary, "save grava o dicionário de missões")
	_verificar(bool(salvo["missoes"]["concluidas"].get("coletar_madeira", false)),
		"save grava a missão concluída")

	# 9) Mundo: NPCs criados, painel, aceite, entrega e HUD.
	var heroi_mundo := _personagem()
	heroi_mundo["ouro"] = 500
	Missoes.normalizar_personagem(heroi_mundo)
	SaveSystem.salvar(heroi_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var npcs_mundo: Array = cena.get("npcs_mundo")
	_verificar(npcs_mundo.size() == 4, "o mundo cria os 4 NPCs")
	if npcs_mundo.is_empty():
		cena.queue_free()
		await process_frame
		quit(1)
		return

	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)

	var npc: Node = npcs_mundo[0]
	cena.jogador_atual.position = npc.global_position + Vector3(0.0, 0.0, 1.5)
	await process_frame
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(bool(cena.get("_npc_aberto")), "E perto do NPC abre a conversa")
	_verificar(cena.painel_npc.visible, "painel do NPC aparece")
	_verificar(str(cena.rotulo_npc_nome.text).contains("Prefeito Valdo"),
		"painel mostra o nome e o cargo do NPC")
	_verificar(cena.lista_missoes_npc.get_child_count() > 0,
		"painel lista as missões do NPC")

	cena.call("_ao_aceitar_missao", "coletar_madeira")
	await process_frame
	_verificar(Missoes.estado(cena.personagem, cena.dados_missoes, "coletar_madeira") == "pronta",
		"aceite pelo painel deixa a missão pronta")
	_verificar(str(cena.rotulo_missao.text).contains("Missão:"),
		"HUD mostra a missão ativa")
	cena.call("_ao_entregar_missao", "coletar_madeira")
	await process_frame
	_verificar(int(cena.personagem.get("ouro", 0)) == 560,
		"entrega pelo painel paga os 60 de ouro")
	_verificar(int(cena.personagem.get("gloria", 0)) == 1,
		"entrega pelo painel paga 1 de Glória")
	_verificar(bool(SaveSystem.carregar()["missoes"]["concluidas"].get("coletar_madeira", false)),
		"save do mundo grava a missão concluída")

	cena.call("_unhandled_input", _tecla(KEY_E))
	await process_frame
	_verificar(not bool(cena.get("_npc_aberto")), "E fecha a conversa com o NPC")

	# 10) Mercado com negociação visível e aplicada.
	var cidade: Node = null
	for entrada in cena.get("cidades_mundo"):
		if is_instance_valid(entrada):
			cidade = entrada
			break
	if cidade != null:
		cena.jogador_atual.position = cidade.global_position + Vector3(2.2, 0.0, 0.0)
		await process_frame
		cena.call("_ao_pressionar_coletar")
		await process_frame
		cena.call("_abrir_mercado")
		await process_frame
		_verificar(str(cena.rotulo_mercado_ouro.text).contains("Negociação"),
			"mercado mostra a negociação por Carisma")
		var ouro_mercado := Mercado.ouro(cena.personagem)
		cena.call("_ao_comprar", "pocao_menor")
		await process_frame
		_verificar(Mercado.ouro(cena.personagem) == ouro_mercado - 22,
			"compra no mercado aplica os 10% de desconto")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)


func _tecla(codigo: int) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento
