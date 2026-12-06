# Teste dos Marcos 61–69: cosmos medieval profundo.
# Cobre espécies e cadeia alimentar, templos/milagres/cisma, catástrofes,
# migração/reconstrução, rotas, diplomacia cósmica, relíquias, equilíbrio,
# finais, crônicas, legado e a interface do Observatório.
extends SceneTree

const Cosmos = preload("res://scripts/cosmos_system.gd")
const Profundo = preload("res://scripts/cosmos_depth_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const Codex = preload("res://scripts/codex_system.gd")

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
			"forca": 30.0, "destreza": 30.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 30.0, "carisma": 30.0,
		},
		"atributos_base": {
			"forca": 30.0, "destreza": 30.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 30.0, "carisma": 30.0,
		},
		"nivel": 50, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 8000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
		"ascensao": {"concluida": true, "raca_id": "elfos", "deus": "Sylvana", "em": 1, "nivel_deus": 3},
		"deus": true,
		"cosmos": {"fe": 400.0, "planetas": []},
	}


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_especies()
	_testar_templo()
	_testar_catastrofes()
	_testar_rotas()
	_testar_diplomacia()
	_testar_reliquias()
	_testar_equilibrio()
	_testar_integracao()
	await _testar_cena()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Profundo.carregar_dados()
	_verificar(Profundo.especies(dados).size() >= 4, "há espécies para semear")
	_verificar(dados.get("catastrofes", []).size() >= 5, "há catástrofes")
	_verificar(not dados.get("rotas", {}).is_empty(), "há regras de rota")
	_verificar(dados.get("finais", []).size() >= 4, "há quatro finais")
	_verificar(dados.get("templos", {}).get("relics", []).size() >= 3, "há relíquias")


func _testar_especies() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	var planeta_id := "planeta_vale"
	var fe_antes := float(Cosmos.estado(heroi).get("fe", 0.0))
	var trigo := Profundo.semear_especie(heroi, planeta_id, "trigo", dados)
	_verificar(bool(trigo.get("ok", false)), "o trigo é semeado")
	_verificar(float(Cosmos.estado(heroi).get("fe", 0.0)) < fe_antes, "semear custa fé")
	var planeta := Cosmos.planeta_por_id(heroi, planeta_id)
	_verificar(planeta.get("especies", []).size() == 1, "a espécie entra no planeta")
	_verificar(float(planeta.get("populacao", 0.0)) > 0.0, "semear aumenta a população")
	_verificar(not Profundo.cronicas(heroi).is_empty(), "semear registra uma crônica")

	var lobos := Profundo.semear_especie(heroi, planeta_id, "lobo", dados)
	_verificar(bool(lobos.get("ok", false)), "o predador é semeado")
	planeta = Cosmos.planeta_por_id(heroi, planeta_id)
	for entrada in planeta.get("especies", []):
		if str(entrada.get("id", "")) == "lobo":
			entrada["populacao"] = 80.0
	var equilibrio := Profundo.equilibrar_cadeia(heroi, planeta_id, dados)
	_verificar(bool(equilibrio.get("ok", false)), "a cadeia alimentar é equilibrada")
	_verificar(bool(equilibrio.get("extincao", false)), "predador em excesso reduz as presas")


func _testar_templo() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	var planeta_id := "planeta_vale"
	var templo := Profundo.construir_templo(heroi, planeta_id, dados)
	_verificar(bool(templo.get("ok", false)), "o templo é construído")
	var planeta := Cosmos.planeta_por_id(heroi, planeta_id)
	_verificar(int(planeta.get("templos", 0)) == 1, "o templo é contado")
	_verificar(float(planeta.get("adoracao", 0.0)) > 0.0, "o templo aumenta a adoração")
	var fe_antes := float(Cosmos.estado(heroi).get("fe", 0.0))
	var milagre := Profundo.milagre(heroi, planeta_id, dados)
	_verificar(bool(milagre.get("ok", false)), "o milagre é realizado")
	_verificar(float(Cosmos.estado(heroi).get("fe", 0.0)) < fe_antes, "o milagre consome fé")
	_verificar(float(planeta.get("estabilidade", 0.0)) > 50.0, "o milagre aumenta a estabilidade")
	var adoracao_antes := float(planeta.get("adoracao", 0.0))
	var cisma := Profundo.cisma(heroi, planeta_id, dados)
	_verificar(bool(cisma.get("ok", false)), "o cisma é resolvido")
	_verificar(float(planeta.get("adoracao", 0.0)) < adoracao_antes, "o cisma reduz a adoração")


func _testar_catastrofes() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	Cosmos.criar_planeta(heroi, "Cinza", 5000.0, dados)
	var planeta_id := str(Cosmos.planetas(heroi)[1].get("id", ""))
	var vida_antes := float(Cosmos.planeta_por_id(heroi, planeta_id).get("vida", 0.0))
	var cometa := Profundo.catastrofe(heroi, planeta_id, "cometa", "", dados)
	_verificar(bool(cometa.get("ok", false)), "o cometa atinge o planeta")
	_verificar(float(Cosmos.planeta_por_id(heroi, planeta_id).get("vida", 0.0)) < vida_antes,
		"a catástrofe reduz a vida")
	var vida_sem_contra := float(Cosmos.planeta_por_id(heroi, planeta_id).get("vida", 0.0))
	Profundo.catastrofe(heroi, planeta_id, "praga", "remedio", dados)
	var com_contra := float(Cosmos.planeta_por_id(heroi, planeta_id).get("vida", 0.0))
	_verificar(com_contra > vida_sem_contra - 14.0, "a contra-medida reduz o dano")

	var destruido := Cosmos.planeta_por_id(heroi, planeta_id)
	destruido["vida"] = 1.0
	destruido["populacao"] = 50.0
	Profundo.catastrofe(heroi, planeta_id, "terremoto", "", dados)
	_verificar(bool(Cosmos.planeta_por_id(heroi, planeta_id).get("destruido", false)),
		"vida zero destrói o planeta")
	var migracao := Profundo.migrar_refugio(heroi, planeta_id, "planeta_vale", dados)
	_verificar(bool(migracao.get("ok", false)), "a migração para o Refúgio funciona")
	var reconstruir := Profundo.reconstruir(heroi, planeta_id, dados)
	_verificar(bool(reconstruir.get("ok", false)), "o planeta pode ser reconstruído")
	_verificar(not bool(Cosmos.planeta_por_id(heroi, planeta_id).get("destruido", true)),
		"o planeta reconstruído volta a viver")


func _testar_rotas() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	Cosmos.criar_planeta(heroi, "Rota Nova", 5100.0, dados)
	var destino_id := str(Cosmos.planetas(heroi)[1].get("id", ""))
	var rota := Profundo.criar_rota(heroi, "planeta_vale", destino_id, "caravana", dados)
	_verificar(bool(rota.get("ok", false)), "a rota é criada")
	var repetida := Profundo.criar_rota(heroi, "planeta_vale", destino_id, "caravana", dados)
	_verificar(not bool(repetida.get("ok", true)), "não se cria a mesma rota duas vezes")
	var rotas: Array = Profundo._estado(heroi).get("rotas", [])
	_verificar(rotas.size() == 1, "a rota é registrada")
	var rota_id := str((rotas[0] as Dictionary).get("id", ""))
	var avancou := false
	for i in 6:
		var passo := Profundo.avancar_rota(heroi, rota_id, dados)
		if bool(passo.get("ok", false)):
			avancou = true
			break
	_verificar(avancou, "a rota pode avançar")
	var bloqueio := Profundo.bloquear_rota(heroi, rota_id, true)
	_verificar(bool(bloqueio.get("ok", false)), "a rota pode ser bloqueada")
	var parada := Profundo.avancar_rota(heroi, rota_id, dados)
	_verificar(not bool(parada.get("ok", true)), "rota bloqueada não avança")


func _testar_diplomacia() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	var presente := Profundo.presente_cosmico(heroi, "deus_elfos", 60, dados)
	_verificar(bool(presente.get("ok", false)), "o presente é entregue")
	var rel := Profundo._relacao_cosmica(heroi, "deus_elfos")
	_verificar(float(rel.get("reputacao", 0.0)) > 20.0, "o presente sobe a reputação")
	rel["reputacao"] = 60.0
	Profundo.dip_set(heroi, "deus_elfos", rel)
	var tratado := Profundo.tratado_cosmico(heroi, "deus_elfos", dados)
	_verificar(bool(tratado.get("ok", false)), "o tratado é assinado")
	_verificar(not Profundo.pode_invadir(heroi, "deus_elfos"), "o tratado impede invasão")
	var guerra := Profundo.guerra_de_fe(heroi, "deus_elfos", dados)
	_verificar(bool(guerra.get("ok", false)), "a guerra de fé é declarada")
	_verificar(Profundo.pode_invadir(heroi, "deus_elfos"), "a guerra quebra o tratado")
	_verificar(float(Profundo._relacao_cosmica(heroi, "deus_elfos").get("reputacao", 0.0)) < 60.0,
		"a guerra reduz a reputação")
	_verificar(rel.get("memoria", []).size() >= 1, "a memória diplomática persiste")


func _testar_reliquias() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	Profundo.construir_templo(heroi, "planeta_vale", dados)
	var disputa := Profundo.disputar_templo(heroi, "planeta_vale", 40.0, dados)
	_verificar(bool(disputa.get("ok", false)), "a disputa do templo é resolvida")
	_verificar(bool(disputa.get("venceu", false)), "força alta vence a disputa")
	_verificar(str(Cosmos.planeta_por_id(heroi, "planeta_vale").get("controlador", "")) == "jogador",
		"o templo fica sob controle do jogador")
	var reliquia := Profundo.tomar_reliquia(heroi, "planeta_vale", "vela_eterna", dados)
	_verificar(bool(reliquia.get("ok", false)), "a relíquia é tomada")
	_verificar(str(Cosmos.planeta_por_id(heroi, "planeta_vale").get("reliquia", "")) == "vela_eterna",
		"a relíquia fica no planeta")
	_verificar(Profundo._estado(heroi).get("relics", []).has("vela_eterna"),
		"a relíquia entra no acervo")


func _testar_equilibrio() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	var planeta := Cosmos.planeta_por_id(heroi, "planeta_vale")
	planeta["vida"] = 100.0
	planeta["populacao"] = 600.0
	planeta["estabilidade"] = 100.0
	planeta["adoracao"] = 80.0
	planeta["templos"] = 6
	planeta["controlador"] = "jogador"
	Profundo.semear_especie(heroi, "planeta_vale", "trigo", dados)
	var equil := Profundo.equilibrio(heroi, dados)
	_verificar(float(equil.get("vida", 0.0)) >= 45.0, "o medidor de vida reflete o planeta")
	_verificar(float(equil.get("ordem", 0.0)) > 0.0, "o medidor de ordem existe")
	var final := Profundo.verificar_final(heroi, dados)
	_verificar(bool(final.get("ok", false)), "um final é alcançado")
	_verificar(not str(Profundo._estado(heroi).get("final", "")).is_empty(),
		"o final é gravado no estado")
	var painel := Profundo.painel_universo(heroi, dados)
	_verificar(painel.contains("Painel do Universo"), "o painel do universo é gerado")
	_verificar(painel.contains("Vale de Aether"), "o painel lista o planeta")
	_verificar(painel.contains("Crônicas"), "o painel mostra as crônicas")


func _testar_integracao() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	var legado := Profundo.garantir_legado(heroi, dados)
	_verificar(bool(legado.get("ok", false)), "o legado é gravado após a Ascensão")
	var planeta := Cosmos.planeta_por_id(heroi, "planeta_vale")
	_verificar(bool(planeta.get("legado", {}).get("estatua", false)), "a estátua é erguida")
	var visita := Profundo.visitar_planeta(heroi, "planeta_vale")
	_verificar(bool(visita.get("ok", false)), "o planeta pode ser visitado")
	_verificar(str(visita.get("texto", "")).contains("estátua"), "a visita mostra o legado")
	var bonus := Profundo.bonus_cruzado(heroi)
	_verificar(float(bonus.get("bonus_defesa", 0.0)) >= 0.0, "o bônus cruzado é calculado")


func _testar_cena() -> void:
	var heroi := _personagem()
	var dados := Profundo.carregar_dados()
	Profundo.normalizar_personagem(heroi, dados)
	Cosmos.criar_planeta(heroi, "Rota Visual", 5200.0, dados)
	var destino_id := str(Cosmos.planetas(heroi)[1].get("id", ""))
	Profundo.criar_rota(heroi, "planeta_vale", destino_id, "caravana", dados)
	Profundo.garantir_legado(heroi, dados)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/CosmosManagement.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var seletor_planeta: OptionButton = cena.get("seletor_planeta") as OptionButton
	var seletor_deus: OptionButton = cena.get("seletor_deus") as OptionButton
	var rotulo: Label = cena.get("rotulo_universo") as Label
	var rotas: HFlowContainer = cena.get("lista_rotas") as HFlowContainer
	_verificar(seletor_planeta != null and seletor_planeta.item_count >= 2,
		"a interface lista os planetas")
	_verificar(seletor_deus != null and seletor_deus.item_count >= 4,
		"a interface lista os deuses cósmicos")
	_verificar(rotulo != null and rotulo.text.contains("Painel do Universo"),
		"a interface mostra o painel do universo")
	_verificar(rotas != null and rotas.get_child_count() >= 2,
		"a interface mostra as rotas e seus comandos")
	cena.call("_ao_visitar_planeta")
	var mensagem: Label = cena.get("rotulo_mensagem") as Label
	_verificar(mensagem != null and (mensagem.text.contains("legado") or mensagem.text.contains("estátua")),
		"visitar pela interface mostra o legado do planeta")
	var salvo := SaveSystem.carregar()
	_verificar(Codex.desbloqueado(salvo, "planeta", "planeta_inicial"),
		"visitar o planeta registra o codex")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
