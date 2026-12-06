# Teste dos Marcos 48–53: fundação RTS da Fase 2.
# Cobre dados, normalização, construções, recrutamento, produção por ciclo,
# poder militar, ondas, vitória/derrota, persistência, cena do Conselho de
# Guerra e acesso pelo painel do reino.
extends SceneTree

const Rts = preload("res://scripts/rts_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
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
	_testar_construcoes()
	_testar_recrutamento()
	_testar_producao()
	_testar_ondas()
	_testar_persistencia()
	await _testar_cena()
	await _testar_integracao_reino()
	_limpar_save()


func _testar_dados() -> void:
	var dados := Rts.carregar_dados()
	_verificar(not dados.is_empty(), "os dados do RTS carregam")
	_verificar(Rts.regra(dados, "limite_unidades", 0.0) > 0.0, "há limite de unidades")
	_verificar(Rts.regra(dados, "limite_construcoes", 0.0) > 0.0, "há limite de construções")
	_verificar(dados.get("construcoes", []).size() >= 5, "há construções medievais")
	_verificar(dados.get("unidades", []).size() >= 4, "há unidades para recrutar")
	_verificar(dados.get("ondas", []).size() >= 3, "há ondas inimigas")
	var castelo := Rts.template(dados, "construcoes", "castelo")
	_verificar(not castelo.is_empty(), "o castelo está definido")
	_verificar(Rts.custo_texto(castelo).contains("Pedra"), "o custo é legível")


func _testar_normalizacao() -> void:
	var heroi := _personagem()
	Rts.normalizar_personagem(heroi, Rts.carregar_dados())
	var recursos := Rts.recursos_atuais(heroi)
	_verificar(float(recursos.get("madeira", 0.0)) > 0.0, "a província começa com madeira")
	_verificar(float(recursos.get("comida", 0.0)) > 0.0, "a província começa com comida")
	_verificar(Rts.construcoes(heroi).is_empty(), "a província começa sem construções")
	_verificar(Rts.unidades(heroi).is_empty(), "a província começa sem exército")
	_verificar(int(Rts.estado(heroi).get("onda", -1)) == 0, "a primeira onda é a zero")


func _testar_construcoes() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Rts.normalizar_personagem(heroi, dados)
	var pedra_antes := float(Rts.recursos_atuais(heroi).get("pedra", 0.0))
	var resultado := Rts.construir(heroi, "castelo", dados)
	_verificar(bool(resultado.get("ok", false)), "o castelo é construído")
	_verificar(Rts.construcoes(heroi).size() == 1, "a construção entra na província")
	_verificar(float(Rts.recursos_atuais(heroi).get("pedra", 0.0)) < pedra_antes,
		"construir gasta pedra")
	_verificar(LogSystem.registros_por_categoria(heroi, "reino").size() >= 1,
		"a construção é registrada no log do reino")

	var desconhecida := Rts.construir(heroi, "castelo_voador", dados)
	_verificar(not bool(desconhecida.get("ok", true)), "construção desconhecida é bloqueada")

	var sem_recurso := _personagem()
	Rts.normalizar_personagem(sem_recurso, dados)
	var estado := Rts.estado(sem_recurso)
	estado["recursos"] = {"madeira": 0.0, "pedra": 0.0, "comida": 0.0, "ouro": 0.0}
	sem_recurso["rts"] = estado
	var bloqueada := Rts.construir(sem_recurso, "castelo", dados)
	_verificar(not bool(bloqueada.get("ok", true)), "sem recursos não há construção")


func _testar_recrutamento() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Rts.normalizar_personagem(heroi, dados)
	var ouro_antes := float(Rts.recursos_atuais(heroi).get("ouro", 0.0))
	var resultado := Rts.recrutar(heroi, "cavaleiro", dados)
	_verificar(bool(resultado.get("ok", false)), "o cavaleiro é recrutado")
	_verificar(Rts.unidades(heroi).size() == 1, "a unidade entra no exército")
	_verificar(float(Rts.recursos_atuais(heroi).get("ouro", 0.0)) < ouro_antes,
		"recrutar gasta ouro")
	var desconhecida := Rts.recrutar(heroi, "dragao", dados)
	_verificar(not bool(desconhecida.get("ok", true)), "unidade desconhecida é bloqueada")

	var limite := _personagem()
	Rts.normalizar_personagem(limite, dados)
	var estado := Rts.estado(limite)
	estado["recursos"] = {"madeira": 9999.0, "pedra": 9999.0, "comida": 9999.0, "ouro": 9999.0}
	for i in 12:
		estado["unidades"].append({"tipo": "aldeao", "nome": "Aldeão"})
	limite["rts"] = estado
	var bloqueado := Rts.recrutar(limite, "aldeao", dados)
	_verificar(not bool(bloqueado.get("ok", true)), "o limite de unidades bloqueia recrutamento")


func _testar_producao() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Rts.normalizar_personagem(heroi, dados)
	Rts.construir(heroi, "madeireira", dados)
	var madeira_antes := float(Rts.recursos_atuais(heroi).get("madeira", 0.0))
	var ciclo := Rts.produzir(heroi, 1, dados)
	_verificar(bool(ciclo.get("ok", false)), "o ciclo de produção roda")
	_verificar(float(Rts.recursos_atuais(heroi).get("madeira", 0.0)) > madeira_antes,
		"a madeireira produz madeira")
	_verificar(int(Rts.estado(heroi).get("ciclos", 0)) == 1, "o ciclo é contado")


func _testar_ondas() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Rts.normalizar_personagem(heroi, dados)
	var onda := Rts.onda_atual(heroi, dados)
	_verificar(not onda.is_empty(), "há uma onda inimiga inicial")
	_verificar(Rts.resumo_onda(heroi, dados).contains("Onda 1"),
		"o resumo mostra a onda atual")

	# Um arqueiro já dá poder suficiente para a primeira onda (poder 10).
	Rts.recrutar(heroi, "arqueiro", dados)
	var poder_antes := Rts.poder_militar(heroi, dados)
	_verificar(poder_antes >= 10.0, "o exército tem poder para a primeira onda")
	var ouro_antes := float(Rts.recursos_atuais(heroi).get("ouro", 0.0))
	var defesa := Rts.defender(heroi, dados)
	_verificar(bool(defesa.get("ok", false)), "a defesa da província é resolvida")
	_verificar(bool(defesa.get("vitoria", false)), "a primeira onda é vencida")
	_verificar(int(Rts.estado(heroi).get("onda", 0)) == 1, "a onda avança após a vitória")
	_verificar(float(Rts.recursos_atuais(heroi).get("ouro", 0.0)) > ouro_antes,
		"a vitória concede recompensa")

	var fraco := _personagem()
	Rts.normalizar_personagem(fraco, dados)
	var estado_fraco := Rts.estado(fraco)
	estado_fraco["onda"] = 2
	fraco["rts"] = estado_fraco
	var derrota := Rts.defender(fraco, dados)
	_verificar(bool(derrota.get("ok", false)), "a derrota também é resolvida")
	_verificar(not bool(derrota.get("vitoria", true)), "sem exército a onda não é vencida")


func _testar_persistencia() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Rts.normalizar_personagem(heroi, dados)
	Rts.construir(heroi, "fazenda", dados)
	Rts.recrutar(heroi, "aldeao", dados)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Rts.normalizar_personagem(salvo, dados)
	_verificar(Rts.construcoes(salvo).size() == 1, "o save guarda construções")
	_verificar(Rts.unidades(salvo).size() == 1, "o save guarda unidades")
	_limpar_save()


func _testar_cena() -> void:
	var heroi := _personagem()
	var dados := Rts.carregar_dados()
	Rts.normalizar_personagem(heroi, dados)
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/RtsWarCouncil.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var construcoes: HFlowContainer = cena.get("lista_construcoes") as HFlowContainer
	var unidades: HFlowContainer = cena.get("lista_unidades") as HFlowContainer
	_verificar(construcoes != null, "o Conselho cria a lista de construções")
	_verificar(unidades != null, "o Conselho cria a lista de unidades")
	_verificar(construcoes != null and construcoes.get_child_count() >= 5,
		"o Conselho mostra as construções medievais")
	_verificar(unidades != null and unidades.get_child_count() >= 4,
		"o Conselho mostra as unidades")
	var defender: Button = cena.get("botao_defender") as Button
	_verificar(defender != null and not defender.disabled, "o botão de defender está ativo")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _testar_integracao_reino() -> void:
	var heroi := _personagem()
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var botao: Button = cena.get("botao_conselho_guerra") as Button
	_verificar(botao != null, "o painel do reino cria o botão do Conselho de Guerra")
	cena.queue_free()
	await process_frame
	_limpar_save()


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
