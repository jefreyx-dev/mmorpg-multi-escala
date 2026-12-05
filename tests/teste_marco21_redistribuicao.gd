# Teste do Marco 21: Glória (moeda premium) e redistribuição paga.
# Cobre o custo em ouro, a devolução dos pontos, a preservação dos bônus de
# classe, a UI da ficha (dois toques para confirmar), o log e a persistência.
# A Glória continua separada: a redistribuição usa ouro, nunca Glória.
extends SceneTree

const Gloria = preload("res://scripts/glory_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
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


# Orc nível 12: 55 pontos ganhos, 10 gastos (2 FOR, 1 DES, 4 VIT, 2 INT, 1 SAB)
# e 45 livres. A base racial fica separada para a redistribuição.
func _personagem() -> Dictionary:
	return {
		"nome": "Teste", "raca_id": "orcs", "raca": "Orcs", "genero": "Masculino",
		"atributos": {
			"forca": 20.0, "destreza": 10.0, "inteligencia": 8.0,
			"vitalidade": 21.0, "sabedoria": 9.0, "carisma": 6.0,
		},
		"atributos_base": {
			"forca": 16.0, "destreza": 9.0, "inteligencia": 6.0,
			"vitalidade": 15.0, "sabedoria": 8.0, "carisma": 6.0,
		},
		"multiplicadores": {
			"forca": 2.0, "destreza": 1.0, "inteligencia": 1.0,
			"vitalidade": 1.5, "sabedoria": 1.0, "carisma": 1.0,
		},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 45,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 500, "gloria": 7, "marco10_migrado": true,
	}


func _run() -> void:
	_testar_regras()
	await _testar_ui()


func _testar_regras() -> void:
	# 1) Custo em ouro cresce com o nível.
	_verificar(Progressao.custo_redistribuicao({"nivel": 1}) == 50, "custo no nível 1 é 50")
	_verificar(Progressao.custo_redistribuicao({"nivel": 12}) == 215, "custo no nível 12 é 215")
	_verificar(Progressao.custo_redistribuicao({"nivel": 100}) == 1535, "custo no nível 100 é 1535")
	_verificar(Progressao.custo_redistribuicao({"nivel": 0}) == 50, "nível inválido usa o custo base")

	# 2) Detecta e devolve os pontos gastos, restaurando a base racial.
	var heroi := _personagem()
	_verificar(Progressao.pontos_gastos(heroi) == 10, "detecta 10 pontos gastos")
	var devolvidos := Progressao.redistribuir_pontos(heroi)
	_verificar(devolvidos == 10, "redistribui 10 pontos")
	_verificar(int(heroi["pontos_atributo"]) == 55, "pontos livres voltam a 55")
	_verificar(Progressao.pontos_gastos(heroi) == 0, "não sobra ponto gasto")
	for atributo in Progressao.ATRIBUTOS:
		_verificar(
			is_equal_approx(float(heroi["atributos"][atributo]), float(heroi["atributos_base"][atributo])),
			"atributo %s volta à base" % atributo
		)

	# 3) Bônus de classe ficam na base e não são redistribuídos.
	var com_classe := _personagem()
	com_classe["atributos"]["forca"] = 30.0      # base 16 + bônus de classe 10 + 2 pontos gastos
	com_classe["atributos_base"]["forca"] = 26.0  # base racial 16 + bônus de classe 10
	_verificar(Progressao.pontos_gastos(com_classe) == 10, "bônus de classe não conta como ponto gasto")
	var devolvidos_classe := Progressao.redistribuir_pontos(com_classe)
	_verificar(devolvidos_classe == 10, "redistribui só os pontos livres")
	_verificar(is_equal_approx(float(com_classe["atributos"]["forca"]), 26.0), "bônus de classe é preservado")

	# 4) Personagem sem base racial não redistribui.
	var sem_base := {"atributos": {"forca": 10.0}, "multiplicadores": {}}
	_verificar(Progressao.redistribuir_pontos(sem_base) == 0, "sem base racial não redistribui")
	_verificar(Progressao.redistribuir_pontos({}) == 0, "personagem vazio não redistribui")

	# 5) Glória continua separada e nunca negativa.
	var moeda := _personagem()
	Gloria.normalizar_personagem(moeda)
	_verificar(Gloria.gloria(moeda) == 7, "Glória é independente do ouro")
	_verificar(not Gloria.gastar(moeda, 99), "não gasta mais Glória do que tem")
	_verificar(Gloria.gloria(moeda) == 7, "gasto falho de Glória não altera o saldo")


func _testar_ui() -> void:
	var heroi := _personagem()
	SaveSystem.salvar(heroi)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	# 1) Ficha abre e mostra o custo.
	cena.call("_alternar_ficha")
	await process_frame
	_verificar(cena.painel_ficha.visible, "ficha abre")
	_verificar(cena.botao_redistribuir != null, "ficha tem botão de redistribuição")
	_verificar(not cena.botao_redistribuir.disabled, "botão habilitado com pontos gastos e ouro")
	_verificar(str(cena.rotulo_redistribuir.text).contains("215"), "rótulo mostra o custo de 215")
	_verificar(str(cena.botao_redistribuir.text).contains("215"), "botão mostra o custo")

	# 2) Primeiro toque só pede confirmação.
	var ouro_antes := int(cena.personagem["ouro"])
	cena.call("_ao_redistribuir_pontos")
	await process_frame
	_verificar(bool(cena.get("_redistribuicao_confirmando")), "primeiro toque pede confirmação")
	_verificar(int(cena.personagem["ouro"]) == ouro_antes, "primeiro toque não cobra ouro")
	_verificar(Progressao.pontos_gastos(cena.personagem) == 10, "primeiro toque não altera atributos")
	_verificar(str(cena.rotulo_ficha_aviso.text).contains("Confirmar"), "aviso pede confirmação")

	# 3) Segundo toque cobra o ouro e redistribui.
	cena.call("_ao_redistribuir_pontos")
	await process_frame
	_verificar(not bool(cena.get("_redistribuicao_confirmando")), "segundo toque conclui")
	_verificar(int(cena.personagem["ouro"]) == ouro_antes - 215, "ouro pago é 215")
	_verificar(Progressao.pontos_gastos(cena.personagem) == 0, "atributos voltam à base")
	_verificar(int(cena.personagem["pontos_atributo"]) == 55, "55 pontos livres após redistribuir")
	_verificar(int(cena.personagem["gloria"]) == 7, "Glória não é usada na redistribuição")
	_verificar(str(cena.rotulo_ficha_aviso.text).contains("concluída"), "aviso confirma a redistribuição")
	_verificar(LogSystem.registros_por_categoria(cena.personagem, "geral").size() >= 1,
		"redistribuição grava no log")

	# 4) Persistência no save.
	cena.call("_salvar_personagem")
	var salvo := SaveSystem.carregar()
	_verificar(int(salvo.get("pontos_atributo", -1)) == 55, "save guarda os pontos devolvidos")
	_verificar(Progressao.pontos_gastos(salvo) == 0, "save guarda os atributos na base")

	# 5) Sem ouro: não redistribui e avisa.
	cena.personagem["ouro"] = 0
	Progressao.distribuir_ponto(cena.personagem, "forca")
	cena.call("_atualizar_ficha")
	cena.call("_ao_redistribuir_pontos")
	cena.call("_ao_redistribuir_pontos")
	await process_frame
	_verificar(Progressao.pontos_gastos(cena.personagem) == 1, "sem ouro os pontos continuam gastos")
	_verificar(str(cena.rotulo_ficha_aviso.text).contains("insuficiente"), "aviso de ouro insuficiente")

	# 6) Sem pontos gastos: botão desabilitado e aviso.
	cena.personagem["atributos"] = (cena.personagem["atributos_base"] as Dictionary).duplicate(true)
	cena.personagem["pontos_atributo"] = 55
	cena.call("_atualizar_ficha")
	_verificar(cena.botao_redistribuir.disabled, "botão desabilitado sem pontos gastos")
	cena.call("_ao_redistribuir_pontos")
	_verificar(str(cena.rotulo_ficha_aviso.text).contains("Nenhum ponto"), "aviso sem pontos gastos")

	# 7) Fechar a ficha devolve o zoom e limpa a confirmação.
	cena.call("_fechar_ficha")
	await process_frame
	_verificar(not cena.painel_ficha.visible, "ficha fecha")
	_verificar(not bool(cena.get("_redistribuicao_confirmando")), "confirmação é limpa ao fechar")

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
