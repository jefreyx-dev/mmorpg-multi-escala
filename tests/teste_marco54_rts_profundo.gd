# Teste dos Marcos 54–57: profundidade da Fase 2.
# Cobre muralhas, torres, portão, cerco, formações, ordens, avatar divino,
# diplomacia, minimapa, persistência e a interface do Conselho de Guerra.
extends SceneTree

const Rts = preload("res://scripts/rts_system.gd")
const Estrategia = preload("res://scripts/rts_strategy_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const Mercado = preload("res://scripts/market_system.gd")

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
		"ouro": 5000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
		"ascensao": {"concluida": true, "raca_id": "elfos", "deus": "Sylvana", "em": 1, "nivel_deus": 3},
		"deus": true,
		"cosmos": {"fe": 200.0, "planetas": []},
	}


func _run() -> void:
	_limpar_save()
	_testar_dados()
	_testar_fortaleza()
	_testar_cerco()
	_testar_torres()
	_testar_formacoes()
	_testar_avatar()
	_testar_diplomacia()
	_testar_minimapa()
	_testar_persistencia()
	await _testar_cena()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Rts.carregar_dados()
	_verificar(not dados.get("muralha", {}).is_empty(), "há regras de muralha")
	_verificar(not dados.get("torre", {}).is_empty(), "há regras de torre")
	_verificar(not dados.get("portao", {}).is_empty(), "há regras de portão")
	_verificar(not dados.get("aríete", {}).is_empty(), "há regras de aríete")
	_verificar(not dados.get("avatar", {}).is_empty(), "há regras do avatar")
	_verificar(dados.get("formacoes", {}).size() >= 4, "há quatro formações")
	var diplomacia := Estrategia.carregar_diplomacia()
	_verificar(not diplomacia.is_empty(), "os dados de diplomacia carregam")
	_verificar(diplomacia.get("relacoes_iniciais", {}).size() >= 4, "há deuses nas relações iniciais")


func _testar_fortaleza() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	var pedra_antes := float(Rts.recursos_atuais(heroi).get("pedra", 0.0))
	var muralha := Estrategia.construir_muralha(heroi, dados)
	_verificar(bool(muralha.get("ok", false)), "a muralha é erguida")
	_verificar(Estrategia.muralhas(heroi) == 1, "a muralha é contada")
	_verificar(float(Rts.recursos_atuais(heroi).get("pedra", 0.0)) < pedra_antes,
		"a muralha gasta pedra")
	_verificar(float(Rts.estado(heroi).get("bonus_defesa", 0.0)) > 0.0,
		"a muralha aumenta a defesa")
	for i in 5:
		Estrategia.construir_muralha(heroi, dados)
	_verificar(Estrategia.muralhas(heroi) <= 4, "o limite de muralhas é respeitado")
	var estado_recursos := Rts.estado(heroi)
	estado_recursos["recursos"] = {
		"madeira": 999.0, "pedra": 999.0, "comida": 999.0, "ouro": 999.0,
	}
	heroi["rts"] = estado_recursos

	var torre := Estrategia.construir_torre(heroi, dados)
	_verificar(bool(torre.get("ok", false)), "a torre é erguida")
	_verificar(Estrategia.torres(heroi) == 1, "a torre é contada")
	_verificar(float(Rts.estado(heroi).get("bonus_torre", 0.0)) > 0.0,
		"a torre aumenta o dano defensivo")

	var portao := Estrategia.construir_portao(heroi, dados)
	_verificar(bool(portao.get("ok", false)), "o portão é construído")
	_verificar(not bool(Estrategia.portao(heroi).get("aberto", true)), "o portão começa fechado")
	var fechado := Estrategia.abrir_portao(heroi, true)
	_verificar(bool(fechado.get("ok", false)), "o portão pode ser aberto")
	_verificar(bool(Estrategia.portao(heroi).get("aberto", false)), "o portão fica aberto")
	Estrategia.abrir_portao(heroi, false)
	Estrategia.portao(heroi)["vida"] = 20.0
	var reparo := Estrategia.reparar_portao(heroi, dados)
	_verificar(bool(reparo.get("ok", false)), "o portão pode ser reparado")
	_verificar(float(Estrategia.portao(heroi).get("vida", 0.0)) >= 100.0, "o reparo restaura a vida")


func _testar_cerco() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	var inicio := Estrategia.iniciar_cerco(heroi, dados)
	_verificar(bool(inicio.get("ok", false)), "o cerco começa")
	_verificar(bool(Estrategia.cerco(heroi).get("ativo", false)), "o cerco fica ativo")
	var rompeu := false
	for i in 4:
		var passo := Estrategia.avancar_cerco(heroi, dados)
		if bool(passo.get("rompeu", false)):
			rompeu = true
			break
	_verificar(rompeu, "o aríete rompe o portão")
	_verificar(not bool(Estrategia.cerco(heroi).get("ativo", true)), "o cerco termina ao romper")


func _testar_torres() -> void:
	var dados := Rts.carregar_dados()
	var inimigos: Array = [
		{"id": "longe", "x": 9.0, "y": 9.0},
		{"id": "perto", "x": 1.0, "y": 0.0},
	]
	var alvo := Estrategia.alvo_mais_proximo(inimigos)
	_verificar(str(alvo.get("id", "")) == "perto", "a torre escolhe o alvo mais próximo")
	var tiro := Estrategia.torre_atira(inimigos, dados)
	_verificar(bool(tiro.get("ok", false)), "a torre atira")
	_verificar(float(tiro.get("dano", 0.0)) > 0.0, "o tiro causa dano")
	_verificar(Estrategia.alvo_mais_proximo([]).is_empty(), "sem alvos a torre não dispara")


func _testar_formacoes() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	Rts.recrutar(heroi, "cavaleiro", dados)
	var poder_base := Estrategia.poder_defensivo(heroi, dados)
	var cunha := Estrategia.aplicar_formacao(heroi, "cunha", dados)
	_verificar(bool(cunha.get("ok", false)), "a formação cunha é adotada")
	var poder_cunha := Estrategia.poder_defensivo(heroi, dados)
	_verificar(poder_cunha >= poder_base, "a formação altera o poder")
	var invalida := Estrategia.aplicar_formacao(heroi, "voar", dados)
	_verificar(not bool(invalida.get("ok", true)), "formação inválida é bloqueada")
	var ordem := Estrategia.comandar(heroi, "atacar")
	_verificar(bool(ordem.get("ok", false)), "a ordem de ataque é transmitida")
	_verificar(str(Rts.estado(heroi).get("ordem", "")) == "atacar", "a ordem fica registrada")
	var ordem_ruim := Estrategia.comandar(heroi, "dançar")
	_verificar(not bool(ordem_ruim.get("ok", true)), "ordem inválida é bloqueada")


func _testar_avatar() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	var ouro_antes := Mercado.ouro(heroi)
	var desceu := Estrategia.descer_avatar(heroi, dados)
	_verificar(bool(desceu.get("ok", false)), "o avatar desce ao campo")
	_verificar(bool(Rts.estado(heroi).get("avatar", {}).get("ativo", false)), "o avatar fica ativo")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "o ritual custa ouro")
	_verificar(float(heroi["cosmos"].get("fe", 0.0)) < 200.0, "o ritual custa fé")
	var poder := Estrategia.poder_climatico(heroi, "tempestade", dados)
	_verificar(bool(poder.get("ok", false)), "o poder climático é conjurado")
	_verificar(float(poder.get("dano", 0.0)) > 0.0, "o poder causa dano")
	_verificar(float(Rts.estado(heroi).get("avatar", {}).get("dano", 0.0)) > 0.0,
		"o dano climático alimenta a defesa")
	var retorno := Estrategia.retornar_avatar(heroi)
	_verificar(bool(retorno.get("ok", false)), "o avatar retorna")
	_verificar(not bool(Rts.estado(heroi).get("avatar", {}).get("ativo", true)), "o avatar deixa o campo")
	_verificar(int(Rts.estado(heroi).get("avatar", {}).get("cooldown", 0)) > 0,
		"o retorno inicia a recarga")
	var sem_deus := _personagem()
	sem_deus["ascensao"] = {"concluida": false}
	sem_deus["deus"] = false
	Estrategia.normalizar_personagem(sem_deus, dados)
	var bloqueado := Estrategia.descer_avatar(sem_deus, dados)
	_verificar(not bool(bloqueado.get("ok", true)), "sem título divino não há avatar")


func _testar_diplomacia() -> void:
	var heroi := _personagem()
	var dados_diplo := Estrategia.carregar_diplomacia()
	Estrategia.normalizar_diplomacia(heroi, dados_diplo)
	var rel := Estrategia.relacao(heroi, "deus_elfos")
	_verificar(not rel.is_empty(), "a relação com os elfos existe")
	_verificar(Estrategia.pode_atacar(heroi, "deus_elfos"), "um neutro pode ser atacado")

	var ouro_antes := Mercado.ouro(heroi)
	var tributo := Estrategia.agir(heroi, "deus_elfos", "tributo", dados_diplo)
	_verificar(bool(tributo.get("ok", false)), "o tributo é aceito")
	_verificar(Mercado.ouro(heroi) < ouro_antes, "o tributo custa ouro")
	_verificar(float(Estrategia.relacao(heroi, "deus_elfos").get("favor", 0.0)) > float(rel.get("favor", 0.0)),
		"o tributo aumenta o favor")

	var alianca := Estrategia.agir(heroi, "deus_elfos", "alianca", dados_diplo)
	if not bool(alianca.get("ok", false)):
		# Garante favor suficiente antes de tentar novamente.
		heroi["diplomacia"]["relacoes"]["deus_elfos"]["favor"] = 60.0
		alianca = Estrategia.agir(heroi, "deus_elfos", "alianca", dados_diplo)
	_verificar(bool(alianca.get("ok", false)), "a aliança é selada")
	_verificar(not Estrategia.pode_atacar(heroi, "deus_elfos"), "a aliança impede ataque")
	_verificar(str(Estrategia.relacao(heroi, "deus_elfos").get("estado", "")) == "aliado",
		"a relação fica aliada")

	var guerra := Estrategia.agir(heroi, "deus_elfos", "guerra_santa", dados_diplo)
	_verificar(bool(guerra.get("ok", false)), "a guerra santa é declarada")
	_verificar(str(Estrategia.relacao(heroi, "deus_elfos").get("estado", "")) == "guerra",
		"a relação fica em guerra")
	_verificar(Estrategia.pode_atacar(heroi, "deus_elfos"), "a guerra permite ataque")
	_verificar(float(heroi["diplomacia"].get("reputacao_global", 0.0)) < 0.0,
		"quebrar a aliança gera penalidade global")

	var tregua := Estrategia.agir(heroi, "deus_elfos", "tregua", dados_diplo)
	_verificar(bool(tregua.get("ok", false)), "a trégua é aceita")
	_verificar(str(Estrategia.relacao(heroi, "deus_elfos").get("estado", "")) == "tregua",
		"a relação fica em trégua")


func _testar_minimapa() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	Rts.recrutar(heroi, "aldeao", dados)
	Estrategia.construir_muralha(heroi, dados)
	var mapa := Estrategia.minimapa(heroi)
	_verificar(mapa.size() == 8 and mapa[0].size() == 8, "o minimapa tem oito por oito")
	_verificar(mapa[4][4] == "C", "o castelo aparece no centro")
	_verificar("\n".join(Rts.estado(heroi).get("alertas", [])).contains("Muralha"),
		"as ações geram alertas")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	Estrategia.construir_muralha(heroi, dados)
	Estrategia.construir_portao(heroi, dados)
	Estrategia.agir(heroi, "deus_elfos", "tributo", Estrategia.carregar_diplomacia())
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Estrategia.normalizar_personagem(salvo, dados)
	_verificar(Estrategia.muralhas(salvo) == 1, "o save guarda as muralhas")
	_verificar(float(Estrategia.portao(salvo).get("max", 0.0)) > 0.0, "o save guarda o portão")
	_verificar(float(Estrategia.relacao(salvo, "deus_elfos").get("favor", 0.0)) > 30.0,
		"o save guarda as relações diplomáticas")


func _testar_cena() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Estrategia.normalizar_personagem(heroi, dados)
	Rts.recrutar(heroi, "aldeao", dados)
	Estrategia.construir_muralha(heroi, dados)
	Estrategia.construir_portao(heroi, dados)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/RtsWarCouncil.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var minimapa: GridContainer = cena.get("minimapa_grade") as GridContainer
	var seletor: OptionButton = cena.get("seletor_deus") as OptionButton
	var rotulo: Label = cena.get("rotulo_fortaleza") as Label
	var construcoes: HFlowContainer = cena.get("lista_construcoes") as HFlowContainer
	var unidades: HFlowContainer = cena.get("lista_unidades") as HFlowContainer
	_verificar(minimapa != null and minimapa.get_child_count() == 64,
		"a interface desenha o minimapa completo")
	_verificar(seletor != null and seletor.item_count >= 4, "a interface lista os deuses")
	_verificar(rotulo != null and rotulo.text.contains("Muralhas"), "a interface mostra a fortaleza")
	_verificar(construcoes != null and construcoes.get_child_count() >= 6,
		"a interface mantém as construções")
	_verificar(unidades != null and unidades.get_child_count() >= 4,
		"a interface mantém o exército")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
