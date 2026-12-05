# Teste do Marco 25: poderes climáticos dos 9 deuses (Fase 2).
# Cobre os dados, o mapeamento por raça, a escala por nível do deus, a mana
# compartilhada, o cooldown por planeta, o desastre (reduz população), a
# bênção (aumenta população), a persistência e o painel do reino com o
# efeito visual no mundo.
extends SceneTree

const Climate = preload("res://scripts/climate_power_system.gd")
const Divino = preload("res://scripts/divine_system.gd")
const Reino = preload("res://scripts/reino_system.gd")
const Ascensao = preload("res://scripts/ascension_system.gd")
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


func _personagem(raca_id: String = "elfos", deus: bool = true) -> Dictionary:
	var personagem := {
		"nome": "Aurora", "raca_id": raca_id, "raca": raca_id, "genero": "Feminino",
		"atributos": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 20.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 25.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"multiplicadores": {
			"forca": 1.0, "destreza": 2.0, "inteligencia": 1.5,
			"vitalidade": 1.0, "sabedoria": 1.0, "carisma": 1.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 200, "gloria": 0, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}
	if deus:
		personagem["ascensao"] = {
			"concluida": true, "raca_id": raca_id,
			"deus": "Sylvana, a Flecheira", "em": 1, "nivel_deus": 1,
		}
		personagem["deus"] = true
	return personagem


func _com_coletores(heroi: Dictionary, quantidade: int) -> void:
	var tipos := ["lenhador", "fazendeiro", "garimpeiro", "canalizador"]
	var lista: Array = []
	for i in quantidade:
		var tipo: String = str(tipos[i % tipos.size()])
		lista.append({
			"id": "%s_%d" % [tipo, i + 1], "tipo": tipo,
			"nivel": 1, "criado_em": 0,
		})
	heroi["reino"] = {
		"recursos": {"madeira": 100.0, "comida": 100.0, "ouro": 100.0, "mana": 100.0},
		"forja": {"madeira": 0.0, "ouro": 0.0, "mana": 0.0},
		"coletores": lista,
		"populacao_maxima": 6,
		"total_criados": quantidade,
		"ultima_producao": 1000.0,
	}


func _preparar_divino(heroi: Dictionary, mana: float, adoracao: float, medo: float,
		agora: float) -> void:
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	div["mana"] = mana
	div["ultima_atualizacao"] = agora
	var entrada := Divino.estado_planeta(heroi)
	entrada["adoracao"] = adoracao
	entrada["medo"] = medo
	entrada["ultimo_desastre"] = 0.0
	entrada["ultima_bencao"] = 0.0
	entrada["ultimo_clima_desastre"] = 0.0
	entrada["ultimo_clima_bencao"] = 0.0


func _run() -> void:
	_testar_dados()
	_testar_mapeamento()
	_testar_escala_nivel()
	_testar_disponibilidade()
	_testar_desastre()
	_testar_bencao()
	_testar_por_planeta()
	_testar_persistencia()
	await _testar_mundo_deus()
	await _testar_mundo_sem_deus()


func _testar_dados() -> void:
	var dados := Climate.carregar_dados()
	var lista := Climate.poderes(dados)
	_verificar(lista.size() == 9, "dados listam os 9 poderes climáticos")
	var ids: Dictionary = {}
	var racas: Dictionary = {}
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var poder: Dictionary = entrada
		var poder_id := str(poder.get("id", ""))
		var raca_id := str(poder.get("raca_id", ""))
		ids[poder_id] = true
		racas[raca_id] = true
		_verificar(not poder_id.is_empty(), "poder tem id")
		_verificar(not raca_id.is_empty(), "poder tem raça")
		_verificar(float(poder.get("dano_base", 0.0)) > 0.0,
			"poder %s tem dano base" % poder_id)
		_verificar(float(poder.get("populacao_base", 0.0)) > 0.0,
			"poder %s tem população de bênção" % poder_id)
		_verificar(float(poder.get("largura_base", 0.0)) > 0.0,
			"poder %s tem largura base" % poder_id)
		_verificar(poder.get("desastre") is Dictionary and poder.get("bencao") is Dictionary,
			"poder %s tem os dois modos" % poder_id)
		_verificar(not Climate.nome_modo(poder, "desastre").is_empty(),
			"poder %s nomeia o desastre" % poder_id)
		_verificar(not Climate.nome_modo(poder, "bencao").is_empty(),
			"poder %s nomeia a bênção" % poder_id)
	_verificar(ids.size() == 9, "os ids dos poderes são únicos")
	_verificar(racas.size() == 9, "cada raça tem um poder")
	var dados_deuses := Ascensao.carregar_dados()
	for entrada in Ascensao.deuses(dados_deuses):
		if not entrada is Dictionary:
			continue
		var raca := str((entrada as Dictionary).get("raca_id", ""))
		_verificar(racas.has(raca), "o deus da raça %s tem poder climático" % raca)
	_verificar(is_equal_approx(Climate.regra(dados, "custo_mana_desastre", 0.0), 40.0),
		"desastre custa 40 de mana")
	_verificar(is_equal_approx(Climate.regra(dados, "custo_mana_bencao", 0.0), 30.0),
		"bênção custa 30 de mana")
	_verificar(is_equal_approx(Climate.regra(dados, "recarga_desastre", 0.0), 90.0),
		"desastre tem recarga de 90 s")
	_verificar(is_equal_approx(Climate.regra(dados, "medo_por_desastre", 0.0), 35.0),
		"desastre climático gera 35 de medo")


func _testar_mapeamento() -> void:
	var dados := Climate.carregar_dados()
	for entrada in Climate.poderes(dados):
		if not entrada is Dictionary:
			continue
		var poder: Dictionary = entrada
		var heroi := _personagem(str(poder.get("raca_id", "")))
		var encontrado := Climate.poder_por_raca(heroi, dados)
		_verificar(str(encontrado.get("id", "")) == str(poder.get("id", "")),
			"raça %s encontra seu poder" % str(poder.get("raca_id", "")))
	_verificar(Climate.poder_por_raca(_personagem("inexistente"), dados).is_empty(),
		"raça desconhecida não tem poder")
	_verificar(str(Climate.poder_por_id(dados, "chuva_flechas").get("raca_id", "")) == "elfos",
		"poder por id encontra a Chuva de Flechas")


func _testar_escala_nivel() -> void:
	var heroi := _personagem("elfos")
	_verificar(Climate.nivel_deus(heroi) == 1, "nível do deus começa em 1")
	_verificar(Climate.dano(heroi) == 1, "Chuva de Flechas tira 1 habitante no nível 1")
	_verificar(Climate.populacao_bencao(heroi) == 1,
		"Orvalho da Floresta devolve 1 habitante no nível 1")
	_verificar(is_equal_approx(Climate.largura(heroi), 16.0),
		"largura da Chuva de Flechas é 16 m no nível 1")

	heroi["ascensao"]["nivel_deus"] = 3
	_verificar(Climate.dano(heroi) == 2, "nível 3 aumenta o dano para 2")
	_verificar(Climate.populacao_bencao(heroi) == 2,
		"nível 3 aumenta a bênção para 2 habitantes")
	_verificar(is_equal_approx(Climate.largura(heroi), 20.0),
		"nível 3 aumenta a largura para 20 m")

	heroi["ascensao"]["nivel_deus"] = 5
	_verificar(Climate.dano(heroi) == 3, "nível 5 aumenta o dano para 3")
	_verificar(is_equal_approx(Climate.largura(heroi), 24.0),
		"nível 5 aumenta a largura para 24 m")

	var orc := _personagem("orcs")
	orc["ascensao"]["nivel_deus"] = 3
	_verificar(Climate.dano(orc) == 3, "Tempestade de Guerra tira 3 habitantes no nível 3")
	_verificar(is_equal_approx(Climate.largura(orc), 18.0),
		"Tempestade de Guerra tem 18 m no nível 3")

	# A normalização da Ascensão garante o nível mínimo 1.
	var sem_nivel := _personagem("elfos")
	sem_nivel["ascensao"].erase("nivel_deus")
	Ascensao.normalizar_personagem(sem_nivel)
	_verificar(Ascensao.nivel_deus(sem_nivel) == 1, "save antigo ganha nível do deus 1")
	sem_nivel["ascensao"]["nivel_deus"] = -4
	Ascensao.normalizar_personagem(sem_nivel)
	_verificar(Ascensao.nivel_deus(sem_nivel) == 1, "nível do deus inválido é corrigido")


func _testar_disponibilidade() -> void:
	var dados := Climate.carregar_dados()
	var agora := 5000.0
	var comum := _personagem("elfos", false)
	_com_coletores(comum, 2)
	_preparar_divino(comum, 100.0, 50.0, 0.0, agora)
	var sem_deus := Climate.disponivel(comum, "desastre", agora, dados)
	_verificar(not bool(sem_deus.get("ok", true)), "não-Deus não usa poder climático")
	_verificar(str(sem_deus.get("texto", "")).contains("Deus"),
		"aviso explica que só um Deus usa o poder")

	var heroi := _personagem("elfos")
	_com_coletores(heroi, 2)
	_preparar_divino(heroi, 0.0, 50.0, 0.0, agora)
	var sem_mana := Climate.disponivel(heroi, "desastre", agora, dados)
	_verificar(not bool(sem_mana.get("ok", true)), "poder sem mana falha")
	_verificar(str(sem_mana.get("texto", "")).contains("Mana insuficiente"),
		"falta de mana é explicada")

	_preparar_divino(heroi, 100.0, 50.0, 0.0, agora)
	_verificar(bool(Climate.disponivel(heroi, "desastre", agora, dados).get("ok", false)),
		"desastre disponível com mana e sem recarga")
	_verificar(bool(Climate.disponivel(heroi, "bencao", agora, dados).get("ok", false)),
		"bênção disponível com mana e sem recarga")

	var resultado := Climate.usar(heroi, "desastre", agora, dados)
	_verificar(bool(resultado.get("ok", false)), "desastre climático é usado")
	var em_recarga := Climate.disponivel(heroi, "desastre", agora + 1.0, dados)
	_verificar(not bool(em_recarga.get("ok", true)), "desastre entra em recarga")
	_verificar(str(em_recarga.get("texto", "")).contains("recarga"),
		"recarga do desastre é explicada")
	_verificar(bool(Climate.disponivel(heroi, "bencao", agora + 1.0, dados).get("ok", false)),
		"bênção tem recarga independente do desastre")
	_verificar(bool(Climate.disponivel(heroi, "desastre", agora + 90.0, dados).get("ok", false)),
		"desastre volta após 90 s")


func _testar_desastre() -> void:
	var dados := Climate.carregar_dados()
	var agora := 5000.0
	var heroi := _personagem("elfos")
	_com_coletores(heroi, 4)
	_preparar_divino(heroi, 100.0, 50.0, 0.0, agora)
	var resultado := Climate.usar(heroi, "desastre", agora, dados)
	_verificar(bool(resultado.get("ok", false)), "desastre atinge o planeta")
	_verificar(Reino.populacao(heroi) == 3, "desastre remove 1 habitante")
	_verificar(int(resultado.get("populacao_antes", 0)) == 4,
		"resultado guarda a população anterior")
	_verificar(int(resultado.get("populacao_depois", 0)) == 3,
		"resultado guarda a população final")
	_verificar(is_equal_approx(Divino.medo(heroi), 35.0), "desastre climático gera 35 de medo")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 35.0),
		"desastre climático reduz 15 de Adoração")
	_verificar(is_equal_approx(Divino.mana(heroi), 60.0), "desastre climático custa 40 de mana")
	_verificar(is_equal_approx(float(resultado.get("largura", 0.0)), 16.0),
		"resultado guarda a largura do poder")
	_verificar(str(resultado.get("texto", "")).contains("Chuva de Flechas"),
		"texto nomeia o poder")
	_verificar(str(resultado.get("texto", "")).contains("Área: 16 m"),
		"texto informa a área do poder")

	var vazio := _personagem("elfos")
	_com_coletores(vazio, 0)
	_preparar_divino(vazio, 100.0, 50.0, 0.0, agora)
	var sem_habitantes := Climate.usar(vazio, "desastre", agora, dados)
	_verificar(bool(sem_habitantes.get("ok", false)),
		"desastre funciona mesmo sem habitantes")
	_verificar(Reino.populacao(vazio) == 0, "população não fica negativa")
	_verificar(is_equal_approx(Divino.medo(vazio), 35.0),
		"desastre sem habitantes ainda gera medo")

	# Orc nível 3: dano 3, mas o planeta só tem 1 habitante.
	var orc := _personagem("orcs")
	_com_coletores(orc, 1)
	orc["ascensao"]["nivel_deus"] = 3
	_preparar_divino(orc, 100.0, 50.0, 0.0, agora)
	var limitado := Climate.usar(orc, "desastre", agora, dados)
	_verificar(bool(limitado.get("ok", false)), "desastre forte é usado")
	_verificar(Reino.populacao(orc) == 0, "dano maior que a população remove só o que existe")
	_verificar(int(limitado.get("populacao_depois", -1)) == 0,
		"resultado do desastre limitado é 0")


func _testar_bencao() -> void:
	var dados := Climate.carregar_dados()
	var agora := 6000.0
	var heroi := _personagem("elfos")
	_com_coletores(heroi, 2)
	_preparar_divino(heroi, 100.0, 30.0, 50.0, agora)
	var resultado := Climate.usar(heroi, "bencao", agora, dados)
	_verificar(bool(resultado.get("ok", false)), "bênção climática é usada")
	_verificar(Reino.populacao(heroi) == 3, "bênção devolve 1 habitante")
	_verificar(is_equal_approx(Divino.medo(heroi), 15.0), "bênção remove 35 de medo")
	_verificar(is_equal_approx(Divino.adoracao(heroi), 40.0),
		"bênção devolve 10 de Adoração")
	_verificar(is_equal_approx(Divino.mana(heroi), 70.0), "bênção custa 30 de mana")
	_verificar(str(resultado.get("texto", "")).contains("Orvalho da Floresta"),
		"texto nomeia a bênção")

	# No limite de população, a bênção ainda remove medo e gasta mana.
	var cheio := _personagem("elfos")
	_com_coletores(cheio, 6)
	_preparar_divino(cheio, 100.0, 30.0, 50.0, agora)
	var no_limite := Climate.usar(cheio, "bencao", agora, dados)
	_verificar(bool(no_limite.get("ok", false)), "bênção funciona com população no máximo")
	_verificar(Reino.populacao(cheio) == 6, "população não passa do máximo")
	_verificar(is_equal_approx(Divino.medo(cheio), 15.0),
		"bênção no máximo ainda remove medo")
	_verificar(str(no_limite.get("texto", "")).contains("máximo"),
		"texto avisa que a população está no máximo")

	# Sem medo, a bênção não deixa o medo negativo.
	var sem_medo := _personagem("elfos")
	_com_coletores(sem_medo, 2)
	_preparar_divino(sem_medo, 100.0, 30.0, 0.0, agora)
	Climate.usar(sem_medo, "bencao", agora, dados)
	_verificar(is_equal_approx(Divino.medo(sem_medo), 0.0), "medo não fica negativo")


func _testar_por_planeta() -> void:
	var dados := Climate.carregar_dados()
	var agora := 7000.0
	var heroi := _personagem("elfos")
	_com_coletores(heroi, 4)
	_preparar_divino(heroi, 100.0, 50.0, 0.0, agora)
	var planetas := Divino.planetas(heroi)
	planetas["planeta_b"] = {
		"adoracao": 50.0, "medo": 0.0,
		"ultimo_desastre": 0.0, "ultima_bencao": 0.0,
		"ultimo_clima_desastre": 0.0, "ultimo_clima_bencao": 0.0,
	}

	var desastre_a := Climate.usar(heroi, "desastre", agora, dados)
	_verificar(bool(desastre_a.get("ok", false)), "desastre no planeta A funciona")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_vale"), 35.0),
		"planeta A recebe o medo")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_b"), 0.0),
		"planeta B não recebe o medo")
	_verificar(is_equal_approx(Divino.mana(heroi), 60.0),
		"mana gasta no planeta A é compartilhada")

	# Troca para o planeta B: o cooldown de A não bloqueia B.
	heroi["planeta"]["id"] = "planeta_b"
	Divino.normalizar_personagem(heroi)
	var div := Divino.divino(heroi)
	div["mana"] = 100.0
	div["ultima_atualizacao"] = agora
	var desastre_b := Climate.usar(heroi, "desastre", agora, dados)
	_verificar(bool(desastre_b.get("ok", false)),
		"desastre no planeta B funciona mesmo com A em recarga")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_b"), 35.0),
		"planeta B recebe o próprio medo")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_vale"), 35.0),
		"planeta A mantém o medo anterior")
	_verificar(is_equal_approx(Divino.mana(heroi), 60.0),
		"a mana continua compartilhada entre os planetas")

	var bencao_b := Climate.usar(heroi, "bencao", agora, dados)
	_verificar(bool(bencao_b.get("ok", false)), "bênção no planeta B funciona")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_b"), 0.0),
		"bênção remove o medo do planeta B")
	_verificar(is_equal_approx(Divino.medo(heroi, "planeta_vale"), 35.0),
		"bênção no planeta B não afeta o planeta A")
	_verificar(is_equal_approx(Divino.mana(heroi), 30.0),
		"bênção também gasta a mana compartilhada")


func _testar_persistencia() -> void:
	var heroi := _personagem("elfos")
	_com_coletores(heroi, 2)
	_preparar_divino(heroi, 77.0, 66.0, 33.0, 8000.0)
	heroi["ascensao"]["nivel_deus"] = 4
	Divino.marcar_cooldown_clima(heroi, "desastre", 8000.0)
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	Ascensao.normalizar_personagem(salvo)
	Divino.normalizar_personagem(salvo)
	_verificar(Ascensao.nivel_deus(salvo) == 4, "save guarda o nível do deus")
	_verificar(is_equal_approx(Divino.mana(salvo), 77.0), "save guarda a mana")
	_verificar(is_equal_approx(Divino.adoracao(salvo), 66.0), "save guarda a Adoração")
	_verificar(is_equal_approx(Divino.medo(salvo), 33.0), "save guarda o medo")
	_verificar(is_equal_approx(
		Divino.restante_cooldown_clima(salvo, "desastre", 8010.0, 90.0), 80.0
	), "save guarda o cooldown do poder climático")
	_verificar(Climate.dano(salvo) == 3, "dano escala com o nível do deus salvo")


func _testar_mundo_deus() -> void:
	var dados := Climate.carregar_dados()
	var heroi := _personagem("elfos", true)
	_com_coletores(heroi, 4)
	_preparar_divino(heroi, 150.0, 50.0, 0.0, Time.get_unix_time_from_system())
	SaveSystem.salvar(heroi)

	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(bool(cena.get("_reino_aberto")), "G abre o painel do reino")
	_verificar(cena.rotulo_clima_info != null, "painel tem o texto do poder climático")
	_verificar(str(cena.rotulo_clima_info.text).contains("Poder climático"),
		"painel mostra o poder climático")
	_verificar(str(cena.rotulo_clima_info.text).contains("Chuva de Flechas"),
		"painel mostra o poder da raça")
	_verificar(str(cena.rotulo_clima_info.text).contains("Deus nível 1"),
		"painel mostra o nível do deus")
	_verificar(cena.botao_clima_desastre != null and cena.botao_clima_bencao != null,
		"painel tem os botões climáticos")
	_verificar(not cena.botao_clima_desastre.disabled,
		"desastre climático começa disponível")
	_verificar(str(cena.botao_clima_desastre.text).contains("Chuva de Flechas"),
		"botão de desastre mostra o nome do poder")

	var populacao_antes := Reino.populacao(cena.personagem)
	var mana_antes := Divino.mana(cena.personagem)
	cena.call("_ao_clima_desastre")
	await process_frame
	_verificar(Reino.populacao(cena.personagem) == populacao_antes - 1,
		"desastre climático remove 1 habitante no mundo")
	_verificar(cena.coletores_mundo.size() == populacao_antes - 1,
		"o mundo recria os coletores após o desastre")
	_verificar(is_equal_approx(Divino.medo(cena.personagem), 35.0),
		"o mundo aplica 35 de medo")
	_verificar(Divino.mana(cena.personagem) < mana_antes,
		"o mundo gasta a mana compartilhada")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("Chuva de Flechas"),
		"painel avisa o poder usado")
	_verificar(get_nodes_in_group("efeito_clima").size() > 0,
		"o efeito climático aparece no mundo")
	_verificar(cena.botao_clima_desastre.disabled,
		"botão de desastre fica em recarga")
	_verificar(_ultimo_log_contem(cena.personagem, "Chuva de Flechas"),
		"o poder é registrado na Sala de Log")

	var salvo := SaveSystem.carregar()
	Ascensao.normalizar_personagem(salvo)
	Divino.normalizar_personagem(salvo)
	_verificar(Divino.restante_cooldown_clima(
		salvo, "desastre", Time.get_unix_time_from_system(), 90.0
	) > 0.0, "o cooldown do desastre é salvo")

	cena.call("_ao_clima_bencao")
	await process_frame
	_verificar(Reino.populacao(cena.personagem) == populacao_antes,
		"bênção climática devolve o habitante")
	_verificar(is_equal_approx(Divino.medo(cena.personagem), 0.0),
		"bênção climática remove o medo")
	_verificar(cena.botao_clima_bencao.disabled,
		"botão de bênção fica em recarga")

	cena.call("_ao_clima_desastre")
	await process_frame
	_verificar(is_equal_approx(Divino.medo(cena.personagem), 0.0),
		"desastre em recarga não muda o medo")
	_verificar(str(cena.rotulo_reino_aviso.text).contains("recarga"),
		"painel explica a recarga do poder")

	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(not bool(cena.get("_reino_aberto")), "G fecha o painel do reino")

	cena.queue_free()
	await process_frame


func _testar_mundo_sem_deus() -> void:
	var comum := _personagem("humanos", false)
	SaveSystem.salvar(comum)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	_verificar(str(cena.rotulo_reino_hud.text).is_empty(),
		"HUD do reino fica vazio para não-Deus")
	cena.call("_unhandled_input", _tecla(KEY_G))
	await process_frame
	_verificar(not bool(cena.get("_reino_aberto")), "não-Deus não abre o painel do reino")
	_verificar(str(cena.rotulo_mensagem_farm.text).contains("Deus"),
		"aviso explica que só um Deus governa o planeta")

	cena.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))


func _ultimo_log_contem(personagem: Dictionary, texto: String) -> bool:
	var bruto: Variant = personagem.get("log", [])
	if not bruto is Array:
		return false
	var lista: Array = bruto
	if lista.is_empty():
		return false
	var ultimo: Variant = lista[lista.size() - 1]
	if not ultimo is Dictionary:
		return false
	return str((ultimo as Dictionary).get("texto", "")).contains(texto)


func _tecla(codigo: Key) -> InputEventKey:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.pressed = true
	return evento
