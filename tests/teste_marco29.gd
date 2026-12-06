# Teste do Marco 29 (camada local): NPC automático offline (IDLE), súplicas
# ao Supremo com preço fixo e limite diário, e mercado entre jogadores
# simulado. O multiplayer online real fica documentado como pendência de
# servidor e o teste confirma que ele não é falsificado.
extends SceneTree

const Marco29 = preload("res://scripts/marco29_system.gd")
const Furia = preload("res://scripts/furia_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Reino = preload("res://scripts/reino_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")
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


func _personagem(deus: bool = true) -> Dictionary:
	var personagem := {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {"pedra_bruta": 2, "madeira_bruta": 2},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 100000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": "elfos",
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_normalizacao()
	_testar_offline()
	_testar_suplicas()
	_testar_mercado()
	_testar_textos()
	_testar_persistencia()
	await _testar_mundo()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Marco29.carregar_dados()
	_verificar(not dados.is_empty(), "os dados do Marco 29 carregam")
	_verificar(Marco29.suplicas(dados).size() == 3, "há três súplicas definidas")
	_verificar(Marco29.regra(dados, "suplica_limite_dia", 0.0) > 0.0,
		"as súplicas têm limite diário")
	_verificar(Marco29.regra(dados, "offline_limite_horas", 0.0) > 0.0,
		"o NPC offline tem limite de horas")
	_verificar(Marco29.regra(dados, "mercado_ofertas", 0.0) > 0.0,
		"o mercado simulado gera ofertas")
	for entrada in Marco29.suplicas(dados):
		if not entrada is Dictionary:
			continue
		var suplica: Dictionary = entrada
		_verificar(not str(suplica.get("nome", "")).is_empty(), "súplica tem nome")
		_verificar(int(suplica.get("custo_ouro", 0)) > 0, "súplica tem preço fixo em ouro")


func _testar_normalizacao() -> void:
	var heroi := _personagem()
	Marco29.normalizar_personagem(heroi)
	var estado := Marco29.estado(heroi)
	_verificar(estado.has("pendente"), "save novo cria o estado do NPC offline")
	_verificar(estado.has("mercado"), "save novo cria o mercado simulado")
	_verificar(int(estado.get("suplicas_hoje", -1)) == 0, "save novo começa sem súplicas")
	_verificar(int(estado.get("vendas_hoje", -1)) == 0, "save novo começa sem vendas")


func _testar_offline() -> void:
	var heroi := _personagem()
	Marco29.normalizar_personagem(heroi)
	var estado := Marco29.estado(heroi)
	estado["ultima_atualizacao"] = 1000.0
	heroi["marco29"] = estado
	var curto := Marco29.registrar_entrada(heroi, 1100.0)
	_verificar(not bool(curto.get("pendente", true)), "ausência curta não gera recompensa")

	var estado2 := Marco29.estado(heroi).duplicate(true)
	estado2["ultima_atualizacao"] = 1000.0
	heroi["marco29"] = estado2
	var entrada := Marco29.registrar_entrada(heroi, 1000.0 + 3600.0)
	_verificar(bool(entrada.get("pendente", false)), "uma hora ausente gera recompensa offline")
	var p := Marco29.pendente(heroi)
	_verificar(int(p.get("ouro", 0)) == 20, "o NPC offline rende o ouro por hora")
	_verificar(int(p.get("xp", 0)) == 30, "o NPC offline rende o XP por hora")

	var ouro_antes := Mercado.ouro(heroi)
	var xp_antes := int(heroi.get("xp_total", 0))
	var coleta := Marco29.coletar_offline(heroi, 5000.0)
	_verificar(bool(coleta.get("ok", false)), "a recompensa offline é coletada")
	_verificar(Mercado.ouro(heroi) > ouro_antes, "a coleta offline adiciona ouro")
	_verificar(int(heroi.get("xp_total", 0)) >= xp_antes, "a coleta offline adiciona XP")
	_verificar(is_zero_approx(float(Marco29.pendente(heroi).get("segundos", -1.0))),
		"a recompensa pendente é limpa depois da coleta")

	# O tempo offline é limitado para não virar farm infinito.
	var cap := _personagem()
	Marco29.normalizar_personagem(cap)
	var estado_cap := Marco29.estado(cap).duplicate(true)
	estado_cap["ultima_atualizacao"] = 1000.0
	cap["marco29"] = estado_cap
	Marco29.registrar_entrada(cap, 1000.0 + 100.0 * 3600.0)
	_verificar(int(Marco29.pendente(cap).get("ouro", 0)) == 160,
		"o NPC offline respeita o limite de horas")


func _testar_suplicas() -> void:
	var heroi := _personagem()
	Marco29.normalizar_personagem(heroi)
	Furia.normalizar_personagem(heroi)
	Divino.normalizar_personagem(heroi)
	var estado_f := Furia.estado(heroi).duplicate(true)
	estado_f["valor"] = 50.0
	heroi["furia"] = estado_f
	var furia_antes := Furia.valor(heroi)
	var ouro_antes := Mercado.ouro(heroi)
	var clemencia := Marco29.suplicar(heroi, "clemencia", 1000.0)
	_verificar(bool(clemencia.get("ok", false)), "a Súplica de Clemência é atendida")
	_verificar(Furia.valor(heroi) < furia_antes, "a clemência reduz a Fúria")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "a súplica gasta ouro")
	_verificar(int(Marco29.estado(heroi).get("suplicas_hoje", 0)) == 1,
		"a súplica conta no limite diário")

	Reino.normalizar_personagem(heroi)
	var madeira_antes := float(Reino.recursos_atuais(heroi).get("madeira", 0.0))
	var prosperidade := Marco29.suplicar(heroi, "prosperidade", 1001.0)
	_verificar(bool(prosperidade.get("ok", false)), "a Súplica de Prosperidade é atendida")
	_verificar(float(Reino.recursos_atuais(heroi).get("madeira", 0.0)) > madeira_antes,
		"a prosperidade adiciona madeira ao reino")

	var ador_antes := Divino.adoracao(heroi)
	var protecao := Marco29.suplicar(heroi, "protecao", 1002.0)
	_verificar(bool(protecao.get("ok", false)), "a Súplica de Proteção é atendida")
	_verificar(Divino.adoracao(heroi) > ador_antes, "a proteção aumenta a Adoração")

	var teto := Marco29.pode_suplicar(heroi, "clemencia", 1003.0)
	_verificar(not bool(teto.get("ok", true)), "o limite diário bloqueia novas súplicas")

	var sem_ouro := _personagem()
	sem_ouro["ouro"] = 0
	Marco29.normalizar_personagem(sem_ouro)
	var bloqueado := Marco29.suplicar(sem_ouro, "clemencia", 1000.0)
	_verificar(not bool(bloqueado.get("ok", true)), "sem ouro a súplica é bloqueada")


func _testar_mercado() -> void:
	var heroi := _personagem()
	Marco29.normalizar_personagem(heroi)
	var catalogo := Inventario.carregar_catalogo()
	var mercado := Marco29.atualizar_mercado(heroi, 1000.0, {}, catalogo)
	var ofertas: Array = mercado.get("ofertas", [])
	_verificar(ofertas.size() > 0, "o mercado simulado gera ofertas")
	_verificar(ofertas.size() <= int(Marco29.regra(Marco29.carregar_dados(), "mercado_ofertas", 4.0)),
		"o mercado respeita o número de ofertas")

	var oferta: Dictionary = ofertas[0]
	var ouro_antes := Mercado.ouro(heroi)
	var compra := Marco29.comprar_oferta(heroi, 0, 1000.0, {}, catalogo)
	_verificar(bool(compra.get("ok", false)), "a oferta simulada é comprada")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "a compra gasta ouro")
	_verificar(int(heroi.get("inventario", {}).get(str(oferta.get("item_id", "")), 0)) > 0,
		"o item comprado entra no inventário")

	var vendas_antes := int(Marco29.estado(heroi).get("vendas_hoje", 0))
	var ouro_venda_antes := Mercado.ouro(heroi)
	var venda := Marco29.vender_item(heroi, "pedra_bruta", 1001.0, {}, catalogo)
	_verificar(bool(venda.get("ok", false)), "o item é vendido ao jogador simulado")
	_verificar(Mercado.ouro(heroi) > ouro_venda_antes, "a venda adiciona ouro")
	_verificar(int(Marco29.estado(heroi).get("vendas_hoje", 0)) == vendas_antes + 1,
		"a venda conta no limite diário")

	var estado := Marco29.estado(heroi).duplicate(true)
	estado["vendas_hoje"] = int(Marco29.regra(Marco29.carregar_dados(), "mercado_limite_dia", 5.0))
	heroi["marco29"] = estado
	var teto := Marco29.vender_item(heroi, "pedra_bruta", 1002.0, {}, catalogo)
	_verificar(not bool(teto.get("ok", true)), "o limite diário bloqueia novas vendas")

	var sem_item := Marco29.vender_item(heroi, "item_inexistente", 1003.0, {}, catalogo)
	_verificar(not bool(sem_item.get("ok", true)), "sem o item a venda é bloqueada")


func _testar_textos() -> void:
	var heroi := _personagem()
	Marco29.normalizar_personagem(heroi)
	var status := Marco29.texto_status(heroi, 1000.0)
	_verificar(status.contains("NPC offline"), "o status mostra o NPC offline")
	_verificar(status.contains("Súplicas"), "o status mostra as súplicas")
	var hud := Marco29.texto_hud(heroi)
	_verificar(hud.contains("NPC offline"), "o HUD mostra o NPC offline")
	var suplicas := Marco29.texto_suplicas(heroi, 1000.0)
	_verificar(suplicas.contains("Súplica"), "o texto lista as súplicas")
	var mercado := Marco29.texto_mercado(heroi, 1000.0)
	_verificar(mercado.contains("Mercado") or mercado.contains("oferta"),
		"o texto mostra o mercado")
	_verificar(not Marco29.texto_multiplayer().is_empty(),
		"o texto do multiplayer documenta a pendência")
	_verificar(not Marco29.multiplayer_online(),
		"o multiplayer online real não é falsificado nesta build")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	Marco29.normalizar_personagem(heroi)
	var estado := Marco29.estado(heroi).duplicate(true)
	estado["ultima_atualizacao"] = 1000.0
	heroi["marco29"] = estado
	Marco29.registrar_entrada(heroi, 1000.0 + 3600.0)
	Marco29.suplicar(heroi, "clemencia", 5000.0)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Marco29.normalizar_personagem(salvo)
	_verificar(float(Marco29.pendente(salvo).get("segundos", 0.0)) > 0.0,
		"o save guarda a recompensa offline pendente")
	_verificar(int(Marco29.estado(salvo).get("suplicas_hoje", 0)) == 1,
		"o save guarda as súplicas do dia")
	_limpar_save()


func _testar_mundo() -> void:
	var heroi := _personagem(true)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var dados_marco29: Dictionary = cena.get("dados_marco29") as Dictionary
	_verificar(not dados_marco29.is_empty(), "o mundo carrega os dados do Marco 29")
	var rotulo: Label = cena.get("rotulo_marco29_info") as Label
	_verificar(rotulo != null, "o painel do reino cria a seção do Marco 29")
	if rotulo != null:
		cena.call("_atualizar_painel_reino")
		_verificar(rotulo.text.contains("NPC offline"), "a seção mostra o NPC offline")
	var botao: Button = cena.get("botao_coletar_offline") as Button
	_verificar(botao != null, "o painel do reino cria o botão de coleta offline")
	var suplica: Button = cena.get("botao_suplica_clemencia") as Button
	_verificar(suplica != null, "o painel do reino cria o botão de súplica")
	var lista: VBoxContainer = cena.get("lista_ofertas_jogadores") as VBoxContainer
	_verificar(lista != null, "o painel do reino cria a lista do mercado simulado")
	var hud: Label = cena.get("rotulo_reino_hud") as Label
	cena.call("_atualizar_hud_reino")
	_verificar(hud != null and hud.text.contains("NPC offline"),
		"o HUD do reino mostra o NPC offline")
	var categoria := LogSystem.nome_categoria(LogSystem.carregar_dados(), "marco29")
	_verificar(categoria == "Marco 29", "a Sala de Log tem a categoria Marco 29")

	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
