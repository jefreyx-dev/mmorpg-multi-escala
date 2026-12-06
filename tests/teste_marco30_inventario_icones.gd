# Teste do Sprint 1 do GDD v4.5:
# - Marco 30/31: ícones vetoriais, filtros, ordenação, comparação e detalhe.
# - Marco 47: mundo aberto em ação (hack-and-slash) e masmorra em turnos.
# Cobre sistema puro, controle de ícone, integração no painel do inventário,
# combate de ação no mundo, recompensa, respawn e modo por contexto.
extends SceneTree

const IconeSistema = preload("res://scripts/icone_item_sistema.gd")
const IconeItem = preload("res://scripts/icone_item.gd")
const CombateModo = preload("res://scripts/combat_mode_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const WorldMob = preload("res://scripts/world_mob.gd")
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


func _personagem() -> Dictionary:
	return {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 30.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 30.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 30.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 30.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [],
		"inventario": {
			"espada_ferro": 1, "pocao_menor": 2, "pedra_bruta": 5,
			"anel_ferro": 1, "picareta": 1,
		},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 5000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}


func _run() -> void:
	_limpar_save()
	_testar_sistema()
	await _testar_icone()
	_testar_modos()
	await _testar_painel()
	await _testar_combate_acao()
	_limpar_save()


func _testar_sistema() -> void:
	var catalogo := Inventario.carregar_catalogo()
	_verificar(not catalogo.is_empty(), "o catálogo de itens carrega")
	var cobertura := IconeSistema.validar_catalogo(catalogo)
	_verificar(int(cobertura.get("total", 0)) > 0, "o catálogo tem itens para testar")
	var por_categoria: Dictionary = cobertura.get("por_categoria", {})
	_verificar(int(por_categoria.get("outro", 0)) == 0,
		"nenhum item do catálogo ficou sem categoria visual")
	_verificar(por_categoria.has("arma"), "o catálogo tem armas")
	_verificar(por_categoria.has("material"), "o catálogo tem materiais")
	_verificar(por_categoria.has("ferramenta"), "o catálogo tem ferramentas")

	var espada := Inventario.buscar_item(catalogo, "espada_ferro")
	_verificar(IconeSistema.categoria_de_item(espada) == "arma",
		"espada é classificada como arma")
	var pocao := Inventario.buscar_item(catalogo, "pocao_menor")
	_verificar(IconeSistema.categoria_de_item(pocao) == "consumivel",
		"poção é classificada como consumível")
	var picareta := Inventario.buscar_item(catalogo, "picareta")
	_verificar(IconeSistema.categoria_de_item(picareta) == "ferramenta",
		"picareta é classificada como ferramenta, não como arma")

	var tooltip := IconeSistema.texto_tooltip(espada, 2)
	_verificar(tooltip.contains("Espada de Ferro"), "o tooltip mostra o nome")
	_verificar(tooltip.contains("Arma"), "o tooltip mostra a categoria")
	_verificar(tooltip.contains("Dano"), "o tooltip mostra o bônus de dano")
	_verificar(tooltip.contains("Quantidade: 2"), "o tooltip mostra a quantidade")

	var itens := Inventario.listar_itens(_personagem(), catalogo)
	var armas := IconeSistema.filtrar_itens(itens, "arma")
	_verificar(not armas.is_empty(), "o filtro de armas encontra itens")
	var so_armas := true
	for item in armas:
		if IconeSistema.categoria_de_item(item) != "arma":
			so_armas = false
	_verificar(so_armas, "o filtro de armas não mistura categorias")

	var por_raridade := IconeSistema.ordenar_itens(itens, "raridade")
	_verificar(por_raridade.size() == itens.size(), "a ordenação preserva todos os itens")
	_verificar(IconeSistema.cor_raridade("Lendário") != IconeSistema.cor_raridade("Comum"),
		"raridades têm cores diferentes")
	_verificar(IconeSistema.rotulo_categoria("achado") == "Achado raro",
		"o rótulo da categoria de achado está correto")


func _testar_icone() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var espada := Inventario.buscar_item(catalogo, "espada_ferro")
	var icone := IconeItem.new()
	icone.configurar(espada, 3)
	root.add_child(icone)
	await process_frame
	_verificar(icone.categoria == "arma", "o controle de ícone assume a categoria")
	_verificar(icone.raridade == "Normal", "o controle de ícone assume a raridade")
	_verificar(icone.tooltip_text.contains("Espada de Ferro"),
		"o controle de ícone expõe o tooltip")
	_verificar(icone.custom_minimum_size.x >= 40.0, "o ícone tem tamanho mínimo legível")
	_verificar(IconeItem._textura_categoria("arma") != null,
		"o SVG da categoria arma carrega em runtime")
	icone.queue_free()
	await process_frame


func _testar_modos() -> void:
	_verificar(CombateModo.e_turnos("masmorra"), "masmorra é combate por turnos")
	_verificar(CombateModo.e_turnos("masmorra_infinita"), "masmorra infinita é por turnos")
	_verificar(CombateModo.e_turnos("nucleo"), "núcleo é por turnos")
	_verificar(CombateModo.e_turnos("ascensao"), "ascensão é por turnos")
	_verificar(not CombateModo.e_turnos("mundo"), "mundo aberto é combate de ação")
	_verificar(CombateModo.modo_para_contexto("mundo") == CombateModo.MODO_ACAO,
		"o contexto do mundo devolve o modo de ação")
	_verificar(CombateModo.rotulo_modo("mundo") == "Ação em tempo real",
		"o rótulo do mundo é ação em tempo real")
	_verificar(CombateModo.deve_abrir_cena_turnos("masmorra"),
		"a masmorra deve abrir a cena de turnos")


func _testar_painel() -> void:
	var heroi := _personagem()
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	cena.call("_atualizar_inventario")

	var grade: GridContainer = cena.get("grade_itens") as GridContainer
	_verificar(grade != null, "o painel do inventário cria a grade de ícones")
	var filtros: HFlowContainer = cena.get("caixa_filtros_itens") as HFlowContainer
	_verificar(filtros != null, "o painel do inventário cria os filtros")
	_verificar(filtros != null and filtros.get_child_count() == 8,
		"há oito filtros de categoria")
	var detalhe: Label = cena.get("rotulo_detalhe_item") as Label
	_verificar(detalhe != null, "o painel do inventário cria o detalhe do item")

	var celulas := grade.get_child_count() if grade != null else 0
	var catalogo := Inventario.carregar_catalogo()
	var itens_atuais := Inventario.listar_itens(cena.get("personagem"), catalogo)
	_verificar(celulas == itens_atuais.size(),
		"a grade mostra todos os tipos da mochila (%d)" % itens_atuais.size())

	cena.call("_ao_filtrar_inventario", "consumivel")
	_verificar(str(cena.get("_filtro_inventario")) == "consumivel",
		"o filtro de consumível fica ativo")
	_verificar(grade != null and grade.get_child_count() == 1,
		"o filtro de consumível mostra apenas a poção")

	cena.call("_ao_filtrar_inventario", "todos")
	var evento := InputEventMouseButton.new()
	evento.pressed = true
	evento.button_index = MOUSE_BUTTON_LEFT
	cena.call("_ao_clicar_celula_item", evento, "espada_ferro")
	_verificar(detalhe != null and detalhe.text.contains("Espada de Ferro"),
		"clicar no ícone mostra o detalhe da espada")
	_verificar(detalhe != null and (detalhe.text.contains("Comparado") or detalhe.text.contains("Nenhum item equipado")),
		"o detalhe compara com o slot equipado")
	var botao: Button = cena.get("botao_equipar_detalhe") as Button
	_verificar(botao != null and botao.visible, "o botão de equipar aparece para arma")

	cena.call("_ao_equipar_selecionado")
	var equipamento: Dictionary = cena.get("personagem").get("equipamento", {})
	_verificar(str(equipamento.get("arma", "")) == "espada_ferro",
		"equipar pelo detalhe move a espada para o slot de arma")
	_verificar(int(cena.get("personagem").get("inventario", {}).get("espada_ferro", 0)) == 0,
		"a espada equipada sai da mochila sem duplicar")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _testar_combate_acao() -> void:
	var heroi := _personagem()
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var jogador: Node3D = cena.get("jogador_atual") as Node3D
	_verificar(jogador != null, "o mundo cria o jogador para o combate de ação")
	var mob := WorldMob.new()
	mob.call("configurar", {
		"id": "lobo_cinzento", "nome": "Lobo de Teste", "nivel": 1,
		"vida": 5, "dano": 1, "recompensa_xp": 10, "respawn": 2.0,
		"visual": "fera", "cor": "8a8a94", "escala": 0.5,
	}, "teste_acao:0")
	cena.add_child(mob)
	await process_frame
	mob.global_position = jogador.global_position + Vector3(2.0, 0.0, 0.0)

	var config := {
		"nome": "Lobo de Teste", "vida": 5, "dano": 1,
		"recompensa_xp": 10, "respawn": 2.0,
	}
	cena.call("_iniciar_combate_acao", mob, config)
	_verificar(bool(cena.get("_acao_ativa")), "E no mundo inicia o combate de ação")
	var hud: Label = cena.get("rotulo_combate_acao") as Label
	_verificar(hud != null and hud.visible, "o HUD do combate de ação aparece")
	_verificar(hud != null and hud.text.contains("Lobo de Teste"),
		"o HUD mostra o nome do inimigo")

	var xp_antes := int(cena.get("personagem").get("xp_total", 0))
	cena.set("_acao_cooldown_jogador", 0.0)
	cena.call("_atacar_combate_acao")
	# A vida do lobo é 5; um golpe de nível 100 deve derrotá-lo.
	_verificar(not bool(cena.get("_acao_ativa")), "o golpe derrota o lobo e encerra a ação")
	_verificar(not bool(mob.call("disponivel")), "o mob derrotado fica indisponível")
	_verificar(int(cena.get("personagem").get("xp_total", 0)) > xp_antes,
		"o combate de ação concede XP")
	var respawns: Dictionary = cena.get("personagem").get("mobs_respawn", {})
	_verificar(respawns.has("teste_acao:0"), "o combate de ação agenda o respawn")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
