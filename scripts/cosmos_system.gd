# Marcos 58–60: cosmos medieval.
# Em vez de naves, o Deus governa por um observatório de pedra, constelações e
# fé. O sistema é puro e data-driven para poder ser testado headless e para
# manter os saves antigos funcionando: o planeta da Fase 1 vira o primeiro
# planeta do cosmos, sem alterar o mundo procedural.
extends RefCounted

const ARQUIVO := "res://data/cosmos.json"
const Mercado = preload("res://scripts/market_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")

const CHAVES_NUMERICAS := ["temperatura", "umidade", "vida", "populacao", "fe"]


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/cosmos.json")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("O arquivo data/cosmos.json contém JSON inválido.")
	return {}


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func custo(dados: Dictionary, acao: String, recurso: String) -> int:
	var custos: Dictionary = dados.get("custos", {})
	var entrada: Dictionary = custos.get(acao, {})
	return int(entrada.get(recurso, 0))


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func _rng(seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(seed)
	return rng


static func _planeta_inicial(personagem: Dictionary) -> Dictionary:
	var planeta: Dictionary = personagem.get("planeta", {})
	var seed := int(planeta.get("seed", 20261204))
	var rng := _rng(seed)
	var temperatura := rng.randf_range(6.0, 28.0)
	var umidade := rng.randf_range(40.0, 75.0)
	return {
		"id": str(planeta.get("id", "planeta_vale")),
		"nome": str(planeta.get("nome", "Vale de Aether")),
		"seed": seed,
		"temperatura": temperatura,
		"umidade": umidade,
		"vida": 45.0,
		"populacao": 120.0,
		"fe": 10.0,
		"bioma": "floresta",
		"bioma_nome": "Floresta",
		"cor": "5f9e5a",
		"origem": "inicial",
		"destruido": false,
	}


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var estado: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
	if estado.is_empty():
		estado = {
			"fe": regra(dados, "fe_inicial", 80.0),
			"planetas": [],
			"ultima_atualizacao": Time.get_unix_time_from_system(),
			"eventos": [],
		}
	if not estado.get("planetas") is Array:
		estado["planetas"] = []
	if estado["planetas"].is_empty():
		estado["planetas"].append(_planeta_inicial(personagem))
	estado["fe"] = maxf(0.0, _numero(estado.get("fe", regra(dados, "fe_inicial", 80.0))))
	if not estado.get("eventos") is Array:
		estado["eventos"] = []
	estado["ultima_atualizacao"] = _numero(
		estado.get("ultima_atualizacao", Time.get_unix_time_from_system()),
		Time.get_unix_time_from_system()
	)
	for planeta in estado["planetas"]:
		if not planeta is Dictionary:
			continue
		for chave in CHAVES_NUMERICAS:
			planeta[chave] = _numero(planeta.get(chave, 0.0))
		planeta["destruido"] = bool(planeta.get("destruido", false))
		_recalcular_bioma(planeta, dados)
	personagem["cosmos"] = estado


static func estado(personagem: Dictionary) -> Dictionary:
	return personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}


static func planetas(personagem: Dictionary) -> Array:
	var e := estado(personagem)
	return e.get("planetas", []) if e.get("planetas") is Array else []


static func planetas_vivos(personagem: Dictionary) -> Array:
	var resultado: Array = []
	for planeta in planetas(personagem):
		if planeta is Dictionary and not bool(planeta.get("destruido", false)):
			resultado.append(planeta)
	return resultado


static func planeta_por_id(personagem: Dictionary, planeta_id: String) -> Dictionary:
	for planeta in planetas(personagem):
		if planeta is Dictionary and str(planeta.get("id", "")) == planeta_id:
			return planeta
	return {}


static func bioma_para(temperatura: float, umidade: float, vida: float, dados: Dictionary) -> Dictionary:
	var biomas: Array = dados.get("biomas", [])
	for entrada in biomas:
		if not entrada is Dictionary:
			continue
		var bioma: Dictionary = entrada
		var valido := true
		if bioma.has("temp_min") and temperatura < float(bioma["temp_min"]):
			valido = false
		if bioma.has("temp_max") and temperatura > float(bioma["temp_max"]):
			valido = false
		if bioma.has("umid_min") and umidade < float(bioma["umid_min"]):
			valido = false
		if bioma.has("umid_max") and umidade > float(bioma["umid_max"]):
			valido = false
		if bioma.has("vida_min") and vida < float(bioma["vida_min"]):
			valido = false
		if valido:
			return bioma
	return {"id": "planicie", "nome": "Planície", "cor": "9fbf72"}


static func _recalcular_bioma(planeta: Dictionary, dados: Dictionary) -> void:
	var bioma := bioma_para(
		_numero(planeta.get("temperatura", 18.0)),
		_numero(planeta.get("umidade", 50.0)),
		_numero(planeta.get("vida", 0.0)),
		dados
	)
	planeta["bioma"] = str(bioma.get("id", "planicie"))
	planeta["bioma_nome"] = str(bioma.get("nome", "Planície"))
	planeta["cor"] = str(bioma.get("cor", "9fbf72"))


static func _habitabilidade(planeta: Dictionary) -> float:
	var temp := _numero(planeta.get("temperatura", 18.0))
	var umidade := _numero(planeta.get("umidade", 50.0))
	var vida := _numero(planeta.get("vida", 0.0))
	var conforto := 1.0 - clampf(absf(temp - 18.0) / 45.0, 0.0, 1.0)
	var agua := 1.0 - clampf(absf(umidade - 55.0) / 60.0, 0.0, 1.0)
	return clampf((conforto * 0.5 + agua * 0.3 + vida / 100.0 * 0.2), 0.0, 1.0)


static func _adicionar_fe(estado: Dictionary, valor: float) -> void:
	estado["fe"] = maxf(0.0, _numero(estado.get("fe", 0.0)) + valor)


static func _gastar_fe(personagem: Dictionary, valor: float) -> bool:
	var estado_atual := estado(personagem)
	if _numero(estado_atual.get("fe", 0.0)) < valor:
		return false
	estado_atual["fe"] = _numero(estado_atual.get("fe", 0.0)) - valor
	personagem["cosmos"] = estado_atual
	return true


static func _texto(dados: Dictionary, chave: String, padrao: String) -> String:
	var textos: Dictionary = dados.get("textos", {})
	return str(textos.get(chave, padrao))


static func recursos_texto(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var e := estado(personagem)
	var vivos := planetas_vivos(personagem).size()
	return "Fé: %d  |  Ouro: %d  |  Planetas vivos: %d/%d" % [
		roundi(_numero(e.get("fe", 0.0))), Mercado.ouro(personagem),
		vivos, roundi(regra(dados, "planetas_max", 9.0)),
	]


static func texto_painel(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var linhas: PackedStringArray = []
	linhas.append(_texto(dados, "titulo", "Observatório de Aether"))
	linhas.append(recursos_texto(personagem, dados))
	linhas.append("")
	for planeta in planetas(personagem):
		if not planeta is Dictionary:
			continue
		if bool(planeta.get("destruido", false)):
			linhas.append("• %s — desfeito" % str(planeta.get("nome", "Planeta")))
			continue
		linhas.append("• %s — %s | %d°C | umidade %d%% | vida %d | pop. %d | fé %d" % [
			str(planeta.get("nome", "Planeta")),
			str(planeta.get("bioma_nome", "Planície")),
			roundi(_numero(planeta.get("temperatura", 18.0))),
			roundi(_numero(planeta.get("umidade", 50.0))),
			roundi(_numero(planeta.get("vida", 0.0))),
			roundi(_numero(planeta.get("populacao", 0.0))),
			roundi(_numero(planeta.get("fe", 0.0))),
		])
	return "\n".join(linhas)


static func criar_planeta(personagem: Dictionary, nome: String, agora: float = -1.0, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var e := estado(personagem)
	if planetas_vivos(personagem).size() >= int(regra(dados, "planetas_max", 9.0)):
		return {"ok": false, "texto": _texto(dados, "limite", "Limite de planetas atingido.")}
	var custo_fe := regra(dados, "custo_criar_fe", 40.0)
	var custo_ouro := roundi(regra(dados, "custo_criar_ouro", 200.0))
	if _numero(e.get("fe", 0.0)) < custo_fe:
		return {"ok": false, "texto": _texto(dados, "sem_fe", "Fé insuficiente.")}
	if Mercado.ouro(personagem) < custo_ouro:
		return {"ok": false, "texto": _texto(dados, "sem_ouro", "Ouro insuficiente.")}
	if not _gastar_fe(personagem, custo_fe):
		return {"ok": false, "texto": _texto(dados, "sem_fe", "Fé insuficiente.")}
	if not Mercado.gastar_ouro(personagem, custo_ouro):
		# Reembolsa a fé se o ouro falhar por qualquer motivo.
		_adicionar_fe(estado(personagem), custo_fe)
		return {"ok": false, "texto": _texto(dados, "sem_ouro", "Ouro insuficiente.")}
	var instante := agora if agora >= 0.0 else Time.get_unix_time_from_system()
	var nome_limpo := nome.strip_edges()
	if nome_limpo.is_empty():
		nome_limpo = "Planeta %d" % (planetas(personagem).size() + 1)
	var seed := absi(hash(nome_limpo + str(instante)))
	var rng := _rng(seed)
	var planeta := {
		"id": "cosmos_%d" % (planetas(personagem).size() + 1),
		"nome": nome_limpo,
		"seed": seed,
		"temperatura": rng.randf_range(-10.0, 38.0),
		"umidade": rng.randf_range(10.0, 80.0),
		"vida": rng.randf_range(0.0, 12.0),
		"populacao": 0.0,
		"fe": 0.0,
		"bioma": "planicie",
		"bioma_nome": "Planície",
		"cor": "9fbf72",
		"origem": "observatorio",
		"destruido": false,
	}
	_recalcular_bioma(planeta, dados)
	e = estado(personagem)
	if not e.get("planetas") is Array:
		e["planetas"] = []
	e["planetas"].append(planeta)
	personagem["cosmos"] = e
	LogSystem.registrar(personagem, "cosmos", "Criou o planeta %s no observatório." % nome_limpo)
	return {
		"ok": true, "texto": "O planeta %s nasceu nas constelações." % nome_limpo,
		"planeta": planeta,
	}


static func terraformar(personagem: Dictionary, planeta_id: String, ajustes: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := planeta_por_id(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou já desfeito."}
	var custo_fe := regra(dados, "custo_terraforma", 8.0)
	if not _gastar_fe(personagem, custo_fe):
		return {"ok": false, "texto": _texto(dados, "sem_fe", "Fé insuficiente.")}
	var antes := _habitabilidade(planeta)
	for chave in ["temperatura", "umidade"]:
		if not ajustes.has(chave):
			continue
		var valor := _numero(planeta.get(chave, 0.0)) + _numero(ajustes[chave])
		var minimo := regra(dados, chave + "_min", 0.0)
		var maximo := regra(dados, chave + "_max", 100.0)
		planeta[chave] = clampf(valor, minimo, maximo)
	_recalcular_bioma(planeta, dados)
	var depois := _habitabilidade(planeta)
	var vida := _numero(planeta.get("vida", 0.0))
	var populacao := _numero(planeta.get("populacao", 0.0))
	if depois > antes:
		vida = minf(regra(dados, "vida_max", 100.0), vida + 2.0)
		populacao = minf(regra(dados, "populacao_max", 100000.0), populacao * 1.05 + 2.0)
	else:
		vida = maxf(0.0, vida - 1.0)
		populacao = maxf(0.0, populacao * 0.97)
	planeta["vida"] = vida
	planeta["populacao"] = populacao
	LogSystem.registrar(
		personagem, "cosmos",
		"Terraformou %s para %s." % [str(planeta.get("nome", "planeta")), str(planeta.get("bioma_nome", "Planície"))]
	)
	return {
		"ok": true,
		"texto": "%s agora é %s." % [
			str(planeta.get("nome", "O planeta")), str(planeta.get("bioma_nome", "Planície"))
		],
		"planeta": planeta,
	}


static func semear_vida(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := planeta_por_id(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou já desfeito."}
	var custo_fe := regra(dados, "custo_semear", 12.0)
	if not _gastar_fe(personagem, custo_fe):
		return {"ok": false, "texto": _texto(dados, "sem_fe", "Fé insuficiente.")}
	var bonus := 18.0 * (0.5 + _habitabilidade(planeta))
	planeta["vida"] = clampf(
		_numero(planeta.get("vida", 0.0)) + bonus,
		regra(dados, "vida_min", 0.0), regra(dados, "vida_max", 100.0)
	)
	planeta["populacao"] = minf(
		regra(dados, "populacao_max", 100000.0),
		_numero(planeta.get("populacao", 0.0)) + 20.0 + bonus
	)
	planeta["fe"] = minf(100.0, _numero(planeta.get("fe", 0.0)) + 2.0)
	_recalcular_bioma(planeta, dados)
	LogSystem.registrar(personagem, "cosmos", "Semeou vida em %s." % str(planeta.get("nome", "planeta")))
	return {
		"ok": true,
		"texto": "A vida floresce em %s (%s)." % [
			str(planeta.get("nome", "planeta")), str(planeta.get("bioma_nome", "Planície"))
		],
		"planeta": planeta,
	}


static func destruir_planeta(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := planeta_por_id(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou já desfeito."}
	if str(planeta.get("origem", "")) == "inicial":
		return {"ok": false, "texto": _texto(dados, "planeta_inicial", "O planeta inicial é protegido.")}
	if planetas_vivos(personagem).size() <= 1:
		return {"ok": false, "texto": "O último planeta vivo não pode ser desfeito."}
	planeta["destruido"] = true
	planeta["vida"] = 0.0
	planeta["populacao"] = 0.0
	planeta["fe"] = 0.0
	_recalcular_bioma(planeta, dados)
	LogSystem.registrar(personagem, "cosmos", "Desfez o planeta %s." % str(planeta.get("nome", "planeta")))
	return {
		"ok": true,
		"texto": "O planeta %s foi desfeito; as constelações guardam o vazio." % str(planeta.get("nome", "planeta")),
		"planeta": planeta,
	}


static func atualizar(personagem: Dictionary, agora: float = -1.0, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var e := estado(personagem)
	var instante := agora if agora >= 0.0 else Time.get_unix_time_from_system()
	var ultima := _numero(e.get("ultima_atualizacao", instante), instante)
	var horas := clampf((instante - ultima) / 3600.0, 0.0, 168.0)
	if horas <= 0.0:
		return {"ok": false, "horas": 0.0, "fe_ganho": 0.0}
	var ganho_fe := 0.0
	var ganho_pop := 0.0
	for planeta in planetas_vivos(personagem):
		var vida := _numero(planeta.get("vida", 0.0))
		var populacao := _numero(planeta.get("populacao", 0.0))
		var fe_local := vida * regra(dados, "ganho_fe_por_vida_hora", 0.02) * horas
		var crescimento := populacao * regra(dados, "crescimento_populacao_hora", 0.01) * horas * (vida / 100.0)
		planeta["fe"] = minf(100.0, _numero(planeta.get("fe", 0.0)) + fe_local)
		planeta["populacao"] = minf(
			regra(dados, "populacao_max", 100000.0), populacao + crescimento
		)
		ganho_fe += fe_local
		ganho_pop += crescimento
	e["ultima_atualizacao"] = instante
	_adicionar_fe(e, ganho_fe)
	personagem["cosmos"] = e
	return {"ok": true, "horas": horas, "fe_ganho": ganho_fe, "populacao_ganha": ganho_pop}
