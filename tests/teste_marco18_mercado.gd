# Teste do Marco 18: Mercado e Ouro.
# Cobre as regras puras (ouro, preço, compra, venda, saldo insuficiente),
# o painel na prefeitura e a persistência do ouro no save.
extends SceneTree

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
	var catalogo := Inventario.carregar_catalogo()

	# 1) Normalização do ouro: campo novo, valor inválido e negativo.
	var vazio := {}
	Mercado.normalizar_ouro(vazio)
	_verificar(vazio.is_empty(), "personagem vazio continua vazio")

	var heroi := _personagem()
	Mercado.normalizar_ouro(heroi)
	_verificar(int(heroi.get("ouro", -1)) == Mercado.OURO_INICIAL,
		"save sem ouro ganha o ouro inicial (%d)" % Mercado.OURO_INICIAL)

	heroi["ouro"] = -50
	Mercado.normalizar_ouro(heroi)
	_verificar(int(heroi.get("ouro", -1)) == 0, "ouro negativo é limitado a 0")

	heroi["ouro"] = 42.9
	Mercado.normalizar_ouro(heroi)
	_verificar(int(heroi.get("ouro", -1)) == 42, "ouro decimal é convertido para inteiro")

	# 2) Preços: estoque fixo e venda a 40%.
	var pocoes := Inventario.buscar_item(catalogo, "pocao_menor")
	_verificar(Mercado.preco_compra(pocoes) == 25, "poção custa 25 no estoque")
	_verificar(Mercado.preco_venda(pocoes) == 10, "venda da poção é 40% (10)")

	var madeira := Inventario.buscar_item(catalogo, "madeira_bruta")
	_verificar(Mercado.preco_compra(madeira) == int(Mercado.PRECO_BASE_RARIDADE["Normal"]),
		"item fora do estoque usa o preço da raridade")

	var lista := Mercado.estoque(catalogo)
	_verificar(not lista.is_empty(), "estoque do mercado tem itens")
	_verificar(Mercado.vende_item("pocao_menor"), "poção está no estoque")
	_verificar(not Mercado.vende_item("madeira_bruta"), "madeira não está no estoque")

	# 3) Compra: desconta o ouro e adiciona à mochila.
	heroi["ouro"] = 100
	var compra := Mercado.comprar(heroi, "pocao_menor", catalogo)
	_verificar(bool(compra.get("ok", false)), "compra com saldo funciona")
	_verificar(int(heroi.get("ouro", 0)) == 75, "compra desconta 25 do ouro")
	_verificar(int(heroi["inventario"].get("pocao_menor", 0)) == 3,
		"compra soma 1 à poção que já existia")

	# 4) Saldo insuficiente não mexe em ouro nem mochila.
	heroi["ouro"] = 5
	var antes_ouro := int(heroi.get("ouro", 0))
	var antes_pocoes := int(heroi["inventario"].get("pocao_menor", 0))
	var sem_saldo := Mercado.comprar(heroi, "pocao_menor", catalogo)
	_verificar(not bool(sem_saldo.get("ok", true)), "compra sem saldo falha")
	_verificar(int(heroi.get("ouro", 0)) == antes_ouro, "compra sem saldo não mexe no ouro")
	_verificar(int(heroi["inventario"].get("pocao_menor", 0)) == antes_pocoes,
		"compra sem saldo não entrega o item")

	# 5) Item fora do estoque não pode ser comprado.
	var fora := Mercado.comprar(heroi, "madeira_bruta", catalogo)
	_verificar(not bool(fora.get("ok", true)), "mercado recusa item fora do estoque")

	# 6) Venda: tira da mochila e soma o ouro.
	heroi["ouro"] = 0
	var venda := Mercado.vender(heroi, "madeira_bruta", catalogo)
	_verificar(bool(venda.get("ok", false)), "venda de item da mochila funciona")
	_verificar(int(heroi["inventario"].get("madeira_bruta", 0)) == 2,
		"venda remove 1 unidade da mochila")
	_verificar(int(heroi.get("ouro", 0)) == Mercado.preco_venda(madeira),
		"venda soma o preço de venda ao ouro")

	# 7) Vender item que não tem falha e não cria ouro.
	var antes_venda_falha := int(heroi.get("ouro", 0))
	var sem_item := Mercado.vender(heroi, "espada_ferro", catalogo)
	_verificar(not bool(sem_item.get("ok", true)), "venda sem o item falha")
	_verificar(int(heroi.get("ouro", 0)) == antes_venda_falha, "venda falha não altera o ouro")

	# 8) Mundo: prefeitura abre o mercado, compra, salva e volta.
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
	_verificar(cena.botao_mercado != null, "prefeitura tem o botão do mercado")
	_verificar(str(cena.rotulo_cidade.text).contains("Mercado"),
		"texto da prefeitura lista o mercado")
	_verificar(str(cena.rotulo_cidade.text).contains("Mercado — comprar e vender itens por ouro"),
		"mercado aparece como serviço ativo")
	_verificar(str(cena.rotulo_progresso.text).contains("Ouro: 200"), "HUD mostra o ouro")

	cena.call("_abrir_mercado")
	await process_frame
	_verificar(bool(cena.get("_mercado_aberto")), "mercado fica marcado como aberto")
	_verificar(cena.painel_mercado.visible, "painel do mercado aparece")
	_verificar(not cena.painel_cidade.visible, "prefeitura some enquanto o mercado está aberto")
	_verificar(str(cena.rotulo_mercado_ouro.text).contains("200"), "mercado mostra o saldo")
	_verificar(cena.lista_mercado_compra.get_child_count() > 0, "coluna de compra tem itens")
	_verificar(cena.lista_mercado_venda.get_child_count() > 0, "coluna de venda lista a mochila")

	var preco_negociado := Mercado.preco_compra_negociado(pocoes, cena.personagem)
	cena.call("_ao_comprar", "pocao_menor")
	await process_frame
	_verificar(int(cena.personagem.get("ouro", 0)) == 200 - preco_negociado,
		"compra pelo painel desconta o preço negociado")
	_verificar(int(cena.personagem["inventario"].get("pocao_menor", 0)) == 3,
		"compra pelo painel entrega a poção")
	_verificar(str(cena.rotulo_mercado_aviso.text).contains("Comprou"),
		"painel avisa a compra")
	_verificar(int(SaveSystem.carregar().get("ouro", -1)) == 200 - preco_negociado,
		"save grava o ouro após comprar")

	cena.call("_ao_vender", "madeira_bruta")
	await process_frame
	_verificar(int(cena.personagem["inventario"].get("madeira_bruta", 0)) == 2,
		"venda pelo painel remove a madeira")
	_verificar(int(cena.personagem.get("ouro", 0)) == 200 - preco_negociado + Mercado.preco_venda(madeira),
		"venda pelo painel soma o ouro")

	# 9) E fecha o mercado e volta à prefeitura, sem fechar a cidade.
	cena.call("_unhandled_input", _tecla_e())
	await process_frame
	_verificar(not bool(cena.get("_mercado_aberto")), "E fecha o mercado")
	_verificar(not cena.painel_mercado.visible, "painel do mercado some com E")
	_verificar(cena.painel_cidade.visible, "E devolve o jogador à prefeitura")
	_verificar(bool(cena.get("_cidade_aberta")), "cidade continua aberta depois do mercado")

	cena.call("_unhandled_input", _tecla_e())
	await process_frame
	_verificar(not bool(cena.get("_cidade_aberta")), "segundo E fecha a prefeitura")
	_verificar(not cena.painel_cidade.visible, "painel da prefeitura some")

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
