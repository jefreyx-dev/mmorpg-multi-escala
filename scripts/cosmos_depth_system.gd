# Marcos 61–69: profundidade do cosmos medieval.
# Espécies e cadeia alimentar, templos e milagres, catástrofes, rotas,
# diplomacia cósmica, relíquias, equilíbrio/finais, crônicas e integração
# das três fases. Tudo é data-driven e persistido no save existente.
extends RefCounted

const Cosmos = preload("res://scripts/cosmos_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")
const Rts = preload("res://scripts/rts_system.gd")

const ARQUIVO := "res://data/cosmos.json"


static func carregar_dados() -> Dictionary:
	return Cosmos.carregar_dados()


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func _estado(personagem: Dictionary) -> Dictionary:
	return Cosmos.estado(personagem)


static func _planeta(personagem: Dictionary, planeta_id: String) -> Dictionary:
	return Cosmos.planeta_por_id(personagem, planeta_id)


static func _cronica(personagem: Dictionary, texto: String) -> void:
	var estado := _estado(personagem)
	var cronicas: Array = estado.get("cronicas", [])
	cronicas.push_front({
		"texto": texto,
		"em": Time.get_unix_time_from_system(),
	})
	while cronicas.size() > 60:
		cronicas.pop_back()
	estado["cronicas"] = cronicas
	personagem["cosmos"] = estado
	LogSystem.registrar(personagem, "cosmos", texto)


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	Cosmos.normalizar_personagem(personagem, dados)
	var estado := _estado(personagem)
	estado["rotas"] = estado.get("rotas", []) if estado.get("rotas") is Array else []
	estado["relics"] = estado.get("relics", []) if estado.get("relics") is Array else []
	estado["catastrofes"] = estado.get("catastrofes", []) if estado.get("catastrofes") is Array else []
	estado["cronicas"] = estado.get("cronicas", []) if estado.get("cronicas") is Array else []
	estado["final"] = str(estado.get("final", ""))
	estado["equilibrio"] = estado.get("equilibrio", {}) if estado.get("equilibrio") is Dictionary else {}
	var dip: Dictionary = estado.get("diplomacia_cosmica", {}) if estado.get("diplomacia_cosmica") is Dictionary else {}
	estado["diplomacia_cosmica"] = dip
	for planeta in Cosmos.planetas(personagem):
		if not planeta is Dictionary:
			continue
		planeta["especies"] = planeta.get("especies", []) if planeta.get("especies") is Array else []
		planeta["templos"] = maxi(0, int(planeta.get("templos", 0)))
		planeta["adoracao"] = clampf(_numero(planeta.get("adoracao", planeta.get("fe", 0.0))), 0.0, 100.0)
		planeta["estabilidade"] = clampf(_numero(planeta.get("estabilidade", 50.0)), 0.0, 100.0)
		planeta["cultura"] = maxi(0, int(planeta.get("cultura", 0)))
		planeta["tecnologia"] = maxi(0, int(planeta.get("tecnologia", 0)))
		planeta["religiao"] = str(planeta.get("religiao", "Aether"))
		planeta["comida"] = maxf(0.0, _numero(planeta.get("comida", 20.0)))
		planeta["controlador"] = str(planeta.get("controlador", "jogador"))
		planeta["reliquia"] = str(planeta.get("reliquia", ""))
		planeta["legado"] = planeta.get("legado", {}) if planeta.get("legado") is Dictionary else {}
	personagem["cosmos"] = estado


static func especies(dados: Dictionary = {}) -> Array:
	if dados.is_empty():
		dados = carregar_dados()
	return dados.get("especies", [])


static func _modelo_especie(dados: Dictionary, especie_id: String) -> Dictionary:
	for entrada in dados.get("especies", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == especie_id:
			return entrada
	return {}


static func semear_especie(personagem: Dictionary, planeta_id: String, especie_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou desfeito."}
	var modelo := _modelo_especie(dados, especie_id)
	if modelo.is_empty():
		return {"ok": false, "texto": "Espécie desconhecida."}
	var custo := _numero(modelo.get("custo_fe", 5.0))
	if not Cosmos._gastar_fe(personagem, custo):
		return {"ok": false, "texto": "Fé insuficiente para semear a espécie."}
	var quantidade := _numero(modelo.get("populacao", 10.0))
	var lista: Array = planeta.get("especies", [])
	var existente := false
	for entrada in lista:
		if entrada is Dictionary and str(entrada.get("id", "")) == especie_id:
			entrada["populacao"] = _numero(entrada.get("populacao", 0.0)) + quantidade
			existente = true
			break
	if not existente:
		lista.append({
			"id": especie_id, "nome": str(modelo.get("nome", especie_id)),
			"tipo": str(modelo.get("tipo", "fauna")), "populacao": quantidade,
		})
	planeta["especies"] = lista
	planeta["populacao"] = minf(
		_numero(dados.get("regras", {}).get("populacao_max", 100000.0)),
		_numero(planeta.get("populacao", 0.0)) + quantidade
	)
	if str(modelo.get("tipo", "")) == "civilizacao":
		planeta["cultura"] = int(planeta.get("cultura", 0)) + 1
	var texto := "%s semeia %s em %s." % [
		str(personagem.get("nome", "O Deus")), str(modelo.get("nome", especie_id)),
		str(planeta.get("nome", "planeta")),
	]
	_cronica(personagem, texto)
	_equilibrar_planeta(personagem, planeta, dados)
	return {"ok": true, "texto": texto, "especie": modelo}


static func _equilibrar_planeta(personagem: Dictionary, planeta: Dictionary, dados: Dictionary) -> Dictionary:
	var predadores := 0.0
	var presas := 0.0
	for entrada in planeta.get("especies", []):
		if not entrada is Dictionary:
			continue
		var tipo := str(entrada.get("tipo", ""))
		var pop := _numero(entrada.get("populacao", 0.0))
		if tipo == "predador":
			predadores += pop
		elif tipo == "fauna" or tipo == "flora":
			presas += pop
	var resultado := {"predadores": predadores, "presas": presas}
	if predadores > 0.0 and presas <= predadores * 0.6:
		var perda := minf(presas, predadores * 0.4)
		for entrada in planeta.get("especies", []):
			if not entrada is Dictionary:
				continue
			if str(entrada.get("tipo", "")) in ["fauna", "flora"]:
				entrada["populacao"] = maxf(0.0, _numero(entrada.get("populacao", 0.0)) - perda / 2.0)
		planeta["populacao"] = maxf(0.0, _numero(planeta.get("populacao", 0.0)) - perda)
		resultado["extincao"] = true
		_cronica(personagem, "A cadeia alimentar de %s se desequilibra; presas diminuem." % str(planeta.get("nome", "planeta")))
	return resultado


static func equilibrar_cadeia(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty():
		return {"ok": false, "texto": "Planeta inválido."}
	var resultado := _equilibrar_planeta(personagem, planeta, dados)
	resultado["ok"] = true
	resultado["texto"] = "Predadores %d, presas %d." % [
		roundi(_numero(resultado.get("predadores", 0.0))),
		roundi(_numero(resultado.get("presas", 0.0))),
	]
	return resultado


static func construir_templo(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou desfeito."}
	var modelo: Dictionary = dados.get("templos", {})
	var custo_fe := _numero(modelo.get("custo_fe", 15.0))
	var custo_ouro := roundi(_numero(modelo.get("custo_ouro", 120.0)))
	if not Cosmos._gastar_fe(personagem, custo_fe):
		return {"ok": false, "texto": "Fé insuficiente para o templo."}
	if not Mercado.gastar_ouro(personagem, custo_ouro):
		Cosmos._adicionar_fe(_estado(personagem), custo_fe)
		return {"ok": false, "texto": "Ouro insuficiente para o templo."}
	planeta["templos"] = int(planeta.get("templos", 0)) + 1
	planeta["adoracao"] = clampf(
		_numero(planeta.get("adoracao", 0.0)) + _numero(modelo.get("adoracao", 0.15)) * 100.0,
		0.0, 100.0
	)
	planeta["estabilidade"] = clampf(_numero(planeta.get("estabilidade", 50.0)) + 4.0, 0.0, 100.0)
	planeta["religiao"] = "Aether"
	_cronica(personagem, "Um templo é erguido em %s." % str(planeta.get("nome", "planeta")))
	return {"ok": true, "texto": "Templo erguido em %s. Adoração: %d." % [
		str(planeta.get("nome", "planeta")), roundi(_numero(planeta.get("adoracao", 0.0)))
	]}


static func milagre(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou desfeito."}
	var custo := 18.0
	if not Cosmos._gastar_fe(personagem, custo):
		return {"ok": false, "texto": "Fé insuficiente para o milagre."}
	planeta["vida"] = minf(100.0, _numero(planeta.get("vida", 0.0)) + 8.0)
	planeta["populacao"] = _numero(planeta.get("populacao", 0.0)) + 30.0
	planeta["estabilidade"] = clampf(_numero(planeta.get("estabilidade", 50.0)) + 8.0, 0.0, 100.0)
	planeta["adoracao"] = clampf(_numero(planeta.get("adoracao", 0.0)) + 5.0, 0.0, 100.0)
	_cronica(personagem, "Um milagre floresce em %s." % str(planeta.get("nome", "planeta")))
	return {"ok": true, "texto": "O milagre fortalece %s." % str(planeta.get("nome", "planeta"))}


static func cisma(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty():
		return {"ok": false, "texto": "Planeta inválido."}
	planeta["adoracao"] = maxf(0.0, _numero(planeta.get("adoracao", 0.0)) - 20.0)
	planeta["estabilidade"] = maxf(0.0, _numero(planeta.get("estabilidade", 50.0)) - 15.0)
	planeta["religiao"] = "Cisma"
	_cronica(personagem, "Um cisma divide os fiéis de %s." % str(planeta.get("nome", "planeta")))
	return {"ok": true, "texto": "O cisma reduz a adoração e a estabilidade."}


static func catastrofe(personagem: Dictionary, planeta_id: String, catastrofe_id: String,
		contra_medida: String = "", dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou desfeito."}
	var modelo: Dictionary = {}
	for entrada in dados.get("catastrofes", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == catastrofe_id:
			modelo = entrada
			break
	if modelo.is_empty():
		return {"ok": false, "texto": "Catástrofe desconhecida."}
	var reducao := 0.0
	if not contra_medida.is_empty() and contra_medida == str(modelo.get("contra", "")):
		reducao = 0.6
	var dano_vida := _numero(modelo.get("dano_vida", 20.0)) * (1.0 - reducao)
	var dano_pop := _numero(modelo.get("dano_populacao", 0.2)) * (1.0 - reducao)
	planeta["vida"] = maxf(0.0, _numero(planeta.get("vida", 0.0)) - dano_vida)
	planeta["populacao"] = maxf(0.0, _numero(planeta.get("populacao", 0.0)) * (1.0 - dano_pop))
	planeta["estabilidade"] = maxf(0.0, _numero(planeta.get("estabilidade", 50.0)) - 12.0 * (1.0 - reducao))
	var estado := _estado(personagem)
	var historico: Array = estado.get("catastrofes", [])
	historico.push_front({"tipo": catastrofe_id, "planeta": planeta_id, "contra": contra_medida, "em": Time.get_unix_time_from_system()})
	while historico.size() > 30:
		historico.pop_back()
	estado["catastrofes"] = historico
	personagem["cosmos"] = estado
	if _numero(planeta.get("vida", 0.0)) <= 0.0:
		planeta["destruido"] = true
		planeta["populacao"] = 0.0
		planeta["fe"] = 0.0
		_cronica(personagem, "%s é destruído pela catástrofe %s." % [
			str(planeta.get("nome", "planeta")), str(modelo.get("nome", catastrofe_id))
		])
	else:
		_cronica(personagem, "%s sofre %s%s." % [
			str(planeta.get("nome", "planeta")), str(modelo.get("nome", catastrofe_id)),
			" (contra-medida reduz o dano)" if reducao > 0.0 else "",
		])
	_atualizar_equilibrio(personagem, dados)
	return {
		"ok": true, "dano_vida": dano_vida, "dano_populacao": dano_pop,
		"destruido": bool(planeta.get("destruido", false)),
		"texto": "%s atinge %s: -%d vida, -%d%% população%s." % [
			str(modelo.get("nome", catastrofe_id)), str(planeta.get("nome", "planeta")),
			roundi(dano_vida), roundi(dano_pop * 100.0),
			" (contra-medida)" if reducao > 0.0 else "",
		],
	}


static func migrar_refugio(personagem: Dictionary, planeta_origem_id: String, planeta_destino_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var origem := _planeta(personagem, planeta_origem_id)
	var destino := _planeta(personagem, planeta_destino_id)
	if origem.is_empty() or destino.is_empty():
		return {"ok": false, "texto": "Planetas inválidos."}
	if bool(destino.get("destruido", false)):
		return {"ok": false, "texto": "O destino está desfeito."}
	var populacao := _numero(origem.get("populacao", 0.0))
	if populacao <= 0.0:
		return {"ok": false, "texto": "Não há população para migrar."}
	var migrada := populacao * 0.5
	origem["populacao"] = populacao - migrada
	destino["populacao"] = _numero(destino.get("populacao", 0.0)) + migrada
	destino["adoracao"] = clampf(_numero(destino.get("adoracao", 0.0)) + 3.0, 0.0, 100.0)
	_cronica(personagem, "Peregrinos migram de %s para %s." % [
		str(origem.get("nome", "planeta")), str(destino.get("nome", "planeta"))
	])
	return {"ok": true, "texto": "Migraram %d pessoas para o Refúgio de %s." % [
		roundi(migrada), str(destino.get("nome", "planeta"))
	]}


static func reconstruir(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty():
		return {"ok": false, "texto": "Planeta inválido."}
	if not bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "O planeta ainda não foi desfeito."}
	if not Cosmos._gastar_fe(personagem, 30.0):
		return {"ok": false, "texto": "Fé insuficiente para reconstruir."}
	planeta["destruido"] = false
	planeta["vida"] = 10.0
	planeta["populacao"] = 5.0
	planeta["fe"] = 1.0
	planeta["estabilidade"] = 20.0
	planeta["especies"] = []
	_cronica(personagem, "O Refúgio reconstrói %s." % str(planeta.get("nome", "planeta")))
	return {"ok": true, "texto": "O planeta %s renasce das cinzas." % str(planeta.get("nome", "planeta"))}


static func criar_rota(personagem: Dictionary, origem_id: String, destino_id: String,
		tipo: String = "caravana", dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var origem := _planeta(personagem, origem_id)
	var destino := _planeta(personagem, destino_id)
	if origem.is_empty() or destino.is_empty() or origem_id == destino_id:
		return {"ok": false, "texto": "Rota inválida."}
	if bool(origem.get("destruido", false)) or bool(destino.get("destruido", false)):
		return {"ok": false, "texto": "Rota entre planetas desfeitos é impossível."}
	var estado := _estado(personagem)
	for rota in estado.get("rotas", []):
		if rota is Dictionary and str(rota.get("origem", "")) == origem_id \
			and str(rota.get("destino", "")) == destino_id:
			return {"ok": false, "texto": "Esta rota já existe."}
	var custo := _numero(dados.get("rotas", {}).get("custo_fe", 10.0))
	if not Cosmos._gastar_fe(personagem, custo):
		return {"ok": false, "texto": "Fé insuficiente para abrir a rota."}
	var rotas: Array = estado.get("rotas", [])
	rotas.append({
		"id": "rota_%d" % (rotas.size() + 1), "origem": origem_id, "destino": destino_id,
		"tipo": tipo, "bloqueada": false, "viagens": 0,
	})
	estado["rotas"] = rotas
	personagem["cosmos"] = estado
	_cronica(personagem, "Uma rota de %s liga %s a %s." % [
		tipo, str(origem.get("nome", "planeta")), str(destino.get("nome", "planeta"))
	])
	return {"ok": true, "texto": "Rota de %s aberta." % tipo}


static func bloquear_rota(personagem: Dictionary, rota_id: String, bloqueada: bool = true) -> Dictionary:
	normalizar_personagem(personagem)
	var estado := _estado(personagem)
	for rota in estado.get("rotas", []):
		if rota is Dictionary and str(rota.get("id", "")) == rota_id:
			rota["bloqueada"] = bloqueada
			personagem["cosmos"] = estado
			return {"ok": true, "texto": "Rota %s." % ("bloqueada" if bloqueada else "reaberta")}
	return {"ok": false, "texto": "Rota não encontrada."}


static func avancar_rota(personagem: Dictionary, rota_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado := _estado(personagem)
	var rota: Dictionary = {}
	for entrada in estado.get("rotas", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == rota_id:
			rota = entrada
			break
	if rota.is_empty():
		return {"ok": false, "texto": "Rota não encontrada."}
	if bool(rota.get("bloqueada", false)):
		return {"ok": false, "texto": "A rota está bloqueada."}
	var origem := _planeta(personagem, str(rota.get("origem", "")))
	var destino := _planeta(personagem, str(rota.get("destino", "")))
	if origem.is_empty() or destino.is_empty():
		return {"ok": false, "texto": "Rota sem planetas vivos."}
	rota["viagens"] = int(rota.get("viagens", 0)) + 1
	var modelo: Dictionary = dados.get("rotas", {})
	var ganho: Dictionary = modelo.get("ganho", {})
	var risco := _numero(modelo.get("risco", 0.2))
	var semente := absi(hash(rota_id + ":" + str(rota["viagens"])))
	var perdeu := float(semente % 100) / 100.0 < risco
	if perdeu:
		rota["bloqueada"] = true
		var perda := roundi(_numero(ganho.get("ouro", 10.0)) * _numero(modelo.get("perda_fracao", 0.5)))
		Mercado.gastar_ouro(personagem, perda)
		_cronica(personagem, "Feras cósmicas atacam a rota %s." % rota_id)
		personagem["cosmos"] = estado
		return {"ok": true, "perdeu": true, "texto": "A caravana foi atacada; a rota fica bloqueada."}
	var ouro := roundi(_numero(ganho.get("ouro", 10.0)))
	var comida := _numero(ganho.get("comida", 5.0))
	Mercado.adicionar_ouro(personagem, ouro)
	origem["comida"] = _numero(origem.get("comida", 0.0)) + comida
	destino["comida"] = _numero(destino.get("comida", 0.0)) + comida
	destino["fe"] = minf(100.0, _numero(destino.get("fe", 0.0)) + 1.0)
	_cronica(personagem, "A rota %s move mercadores e peregrinos." % rota_id)
	personagem["cosmos"] = estado
	return {"ok": true, "perdeu": false, "ouro": ouro, "texto": "A rota rendeu %d de ouro." % ouro}


# --- Marco 65: diplomacia cósmica ---

static func _relacao_cosmica(personagem: Dictionary, deus_id: String) -> Dictionary:
	var estado := _estado(personagem)
	var dip: Dictionary = estado.get("diplomacia_cosmica", {})
	var rel: Dictionary = dip.get(deus_id, {}) if dip.get(deus_id) is Dictionary else {}
	if rel.is_empty():
		rel = {"reputacao": 20.0, "tratado": false, "memoria": []}
	dip[deus_id] = rel
	estado["diplomacia_cosmica"] = dip
	personagem["cosmos"] = estado
	return rel


static func presente_cosmico(personagem: Dictionary, deus_id: String, ouro: int = 60, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not Mercado.gastar_ouro(personagem, maxi(1, ouro)):
		return {"ok": false, "texto": "Ouro insuficiente para o presente."}
	var rel := _relacao_cosmica(personagem, deus_id)
	rel["reputacao"] = clampf(_numero(rel.get("reputacao", 0.0)) + ouro * 0.12, -100.0, 100.0)
	var memoria: Array = rel.get("memoria", [])
	memoria.push_front("Presente de %d ouro." % ouro)
	rel["memoria"] = memoria
	dip_set(personagem, deus_id, rel)
	_cronica(personagem, "Um presente diplomático chega a %s." % deus_id)
	return {"ok": true, "reputacao": rel["reputacao"], "texto": "O presente sobe a reputação para %d." % roundi(_numero(rel["reputacao"]))}


static func dip_set(personagem: Dictionary, deus_id: String, rel: Dictionary) -> void:
	var estado := _estado(personagem)
	var dip: Dictionary = estado.get("diplomacia_cosmica", {})
	dip[deus_id] = rel
	estado["diplomacia_cosmica"] = dip
	personagem["cosmos"] = estado


static func tratado_cosmico(personagem: Dictionary, deus_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var rel := _relacao_cosmica(personagem, deus_id)
	if bool(rel.get("tratado", false)):
		return {"ok": false, "texto": "O tratado já existe."}
	if _numero(rel.get("reputacao", 0.0)) < 45.0:
		return {"ok": false, "texto": "Reputação insuficiente para o tratado."}
	rel["tratado"] = true
	dip_set(personagem, deus_id, rel)
	_cronica(personagem, "Um tratado cósmico é assinado com %s." % deus_id)
	return {"ok": true, "texto": "Tratado assinado; a invasão de %s é impedida." % deus_id}


static func pode_invadir(personagem: Dictionary, deus_id: String) -> bool:
	return not bool(_relacao_cosmica(personagem, deus_id).get("tratado", false))


static func guerra_de_fe(personagem: Dictionary, deus_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var rel := _relacao_cosmica(personagem, deus_id)
	rel["tratado"] = false
	rel["reputacao"] = _numero(rel.get("reputacao", 0.0)) - 35.0
	dip_set(personagem, deus_id, rel)
	_cronica(personagem, "Uma guerra de fé começa contra %s." % deus_id)
	return {"ok": true, "texto": "A guerra de fé foi declarada."}


# --- Marco 66: templos e relíquias disputáveis ---

static func disputar_templo(personagem: Dictionary, planeta_id: String, forca: float = 10.0, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty() or bool(planeta.get("destruido", false)):
		return {"ok": false, "texto": "Planeta inválido ou desfeito."}
	if int(planeta.get("templos", 0)) <= 0:
		return {"ok": false, "texto": "Não há templo para disputar."}
	var defesa := 8.0 + _numero(planeta.get("estabilidade", 50.0)) * 0.1
	var venceu := forca >= defesa or _numero(planeta.get("adoracao", 0.0)) >= 50.0
	if venceu:
		planeta["controlador"] = "jogador"
		planeta["adoracao"] = clampf(_numero(planeta.get("adoracao", 0.0)) + 6.0, 0.0, 100.0)
		_cronica(personagem, "O templo de %s passa ao controle do Deus." % str(planeta.get("nome", "planeta")))
		return {"ok": true, "venceu": true, "texto": "O templo de %s agora serve ao seu Deus." % str(planeta.get("nome", "planeta"))}
	planeta["controlador"] = "outro"
	_cronica(personagem, "O templo de %s é tomado por outro deus." % str(planeta.get("nome", "planeta")))
	return {"ok": true, "venceu": false, "texto": "A disputa falha; o templo passa a outro deus."}


static func tomar_reliquia(personagem: Dictionary, planeta_id: String, reliquia_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty():
		return {"ok": false, "texto": "Planeta inválido."}
	var modelo: Dictionary = {}
	for entrada in dados.get("templos", {}).get("relics", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == reliquia_id:
			modelo = entrada
			break
	if modelo.is_empty():
		return {"ok": false, "texto": "Relíquia desconhecida."}
	planeta["reliquia"] = reliquia_id
	var estado := _estado(personagem)
	var relics: Array = estado.get("relics", [])
	if not relics.has(reliquia_id):
		relics.append(reliquia_id)
	estado["relics"] = relics
	personagem["cosmos"] = estado
	planeta["fe"] = minf(100.0, _numero(planeta.get("fe", 0.0)) + _numero(modelo.get("bonus_fe", 0.0)))
	planeta["vida"] = minf(100.0, _numero(planeta.get("vida", 0.0)) + _numero(modelo.get("bonus_vida", 0.0)))
	planeta["populacao"] = _numero(planeta.get("populacao", 0.0)) + _numero(modelo.get("bonus_populacao", 0.0))
	_cronica(personagem, "A relíquia %s chega a %s." % [
		str(modelo.get("nome", reliquia_id)), str(planeta.get("nome", "planeta"))
	])
	return {"ok": true, "texto": "%s concede sua aura a %s." % [
		str(modelo.get("nome", reliquia_id)), str(planeta.get("nome", "planeta"))
	]}


# --- Marco 67–68: equilíbrio, finais, crônicas e painel ---

static func _atualizar_equilibrio(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var planetas := Cosmos.planetas_vivos(personagem)
	var vida_total := 0.0
	var populacao_total := 0.0
	var ordem := 0.0
	var caos := 0.0
	var controlados := 0
	for planeta in planetas:
		if not planeta is Dictionary:
			continue
		vida_total += _numero(planeta.get("vida", 0.0))
		populacao_total += _numero(planeta.get("populacao", 0.0))
		ordem += _numero(planeta.get("estabilidade", 50.0)) * 0.2 + int(planeta.get("templos", 0)) * 4.0
		caos += 100.0 - _numero(planeta.get("estabilidade", 50.0))
		if str(planeta.get("controlador", "")) == "jogador":
			controlados += 1
	var destruidos := 0
	for planeta in Cosmos.planetas(personagem):
		if planeta is Dictionary and bool(planeta.get("destruido", false)):
			destruidos += 1
	var estado := _estado(personagem)
	var dip: Dictionary = estado.get("diplomacia_cosmica", {})
	var tratados := 0
	for deus_id in dip:
		if dip[deus_id] is Dictionary and bool(dip[deus_id].get("tratado", false)):
			tratados += 1
	ordem += tratados * 8.0
	caos += destruidos * 12.0
	var vazio := destruidos * 18.0
	var equil := {
		"ordem": clampf(ordem, 0.0, 100.0),
		"caos": clampf(caos, 0.0, 100.0),
		"vida": clampf(vida_total, 0.0, 100.0),
		"vazio": clampf(vazio, 0.0, 100.0),
		"populacao": populacao_total,
		"planetas": planetas.size(),
		"controlados": controlados,
	}
	estado["equilibrio"] = equil
	personagem["cosmos"] = estado
	return equil


static func equilibrio(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	normalizar_personagem(personagem, dados)
	return _atualizar_equilibrio(personagem, dados)


static func verificar_final(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var equil := _atualizar_equilibrio(personagem, dados)
	var final_id := ""
	var vivos := Cosmos.planetas_vivos(personagem)
	if vivos.is_empty():
		final_id = "extincao"
	elif float(equil.get("vida", 0.0)) >= 45.0 and float(equil.get("populacao", 0.0)) >= 300.0 \
		and float(equil.get("ordem", 0.0)) >= 40.0 and float(equil.get("caos", 0.0)) <= 60.0:
		final_id = "ascensao"
	elif int(equil.get("controlados", 0)) >= vivos.size() and float(equil.get("ordem", 0.0)) >= 65.0 \
		and float(equil.get("caos", 0.0)) < 45.0:
		final_id = "tirania"
	elif float(equil.get("ordem", 0.0)) >= 35.0 and float(equil.get("ordem", 0.0)) <= 80.0 \
		and float(equil.get("vida", 0.0)) >= 35.0 and float(equil.get("caos", 0.0)) <= 55.0:
		final_id = "equilibrio"
	if final_id.is_empty():
		return {"ok": false, "texto": "O cosmos ainda não encontrou seu final."}
	var modelo: Dictionary = {}
	for entrada in dados.get("finais", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == final_id:
			modelo = entrada
			break
	var estado := _estado(personagem)
	estado["final"] = final_id
	personagem["cosmos"] = estado
	_cronica(personagem, "Final alcançado: %s." % str(modelo.get("nome", final_id)))
	return {
		"ok": true, "final": final_id, "nome": str(modelo.get("nome", final_id)),
		"texto": str(modelo.get("texto", "O cosmos encontrou seu final.")),
	}


static func deuses_lista() -> Array:
	var arquivo := FileAccess.open("res://data/deuses.json", FileAccess.READ)
	if arquivo == null:
		return []
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if not dados is Dictionary:
		return []
	return dados.get("deuses", [])


static func cronicas(personagem: Dictionary) -> Array:
	var estado := _estado(personagem)
	return estado.get("cronicas", []) if estado.get("cronicas") is Array else []


static func painel_universo(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var equil := _atualizar_equilibrio(personagem, dados)
	var linhas: PackedStringArray = []
	linhas.append("Painel do Universo — %s" % str(dados.get("textos", {}).get("titulo", "Observatório de Aether")))
	linhas.append("Planetas vivos: %d | População: %d | Ordem: %d | Caos: %d | Vida: %d | Vazio: %d" % [
		int(equil.get("planetas", 0)), roundi(_numero(equil.get("populacao", 0.0))),
		roundi(_numero(equil.get("ordem", 0.0))), roundi(_numero(equil.get("caos", 0.0))),
		roundi(_numero(equil.get("vida", 0.0))), roundi(_numero(equil.get("vazio", 0.0))),
	])
	var estado := _estado(personagem)
	linhas.append("Rotas: %d | Relíquias: %d | Final: %s" % [
		estado.get("rotas", []).size(), estado.get("relics", []).size(),
		str(estado.get("final", "não alcançado")),
	])
	linhas.append("")
	for planeta in Cosmos.planetas(personagem):
		if not planeta is Dictionary:
			continue
		if bool(planeta.get("destruido", false)):
			linhas.append("• %s — desfeito" % str(planeta.get("nome", "Planeta")))
			continue
		linhas.append("• %s — %s | pop. %d | fé %d | templos %d | %s" % [
			str(planeta.get("nome", "Planeta")), str(planeta.get("bioma_nome", "Planície")),
			roundi(_numero(planeta.get("populacao", 0.0))),
			roundi(_numero(planeta.get("fe", 0.0))), int(planeta.get("templos", 0)),
			str(planeta.get("controlador", "jogador")),
		])
	var cronicas_lista: Array = estado.get("cronicas", [])
	if not cronicas_lista.is_empty():
		linhas.append("")
		linhas.append("Crônicas recentes:")
		for i in mini(5, cronicas_lista.size()):
			var entrada: Dictionary = cronicas_lista[i]
			linhas.append("· %s" % str(entrada.get("texto", "")))
	return "\n".join(linhas)


# --- Marco 69: integração das três fases ---

static func garantir_legado(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var ascensao: Dictionary = personagem.get("ascensao", {}) if personagem.get("ascensao") is Dictionary else {}
	if not bool(ascensao.get("concluida", false)) and not bool(personagem.get("deus", false)):
		return {"ok": false, "texto": "O legado começa após a Ascensão."}
	var estado := _estado(personagem)
	if bool(estado.get("legado_criado", false)):
		return {"ok": true, "texto": "O legado já está gravado no cosmos."}
	var planetas := Cosmos.planetas_vivos(personagem)
	if planetas.is_empty():
		return {"ok": false, "texto": "Não há planeta para receber o legado."}
	var inicial: Dictionary = planetas[0]
	var legado: Dictionary = inicial.get("legado", {}) if inicial.get("legado") is Dictionary else {}
	legado["estatua"] = true
	legado["deus"] = str(ascensao.get("deus", personagem.get("nome", "O Deus")))
	legado["provincia"] = "Província de %s" % str(personagem.get("nome", "Aether"))
	legado["reino"] = Rts.construcoes(personagem).size()
	inicial["legado"] = legado
	estado["legado_criado"] = true
	personagem["cosmos"] = estado
	_cronica(personagem, "Uma estátua do Deus é erguida em %s." % str(inicial.get("nome", "planeta")))
	return {"ok": true, "texto": "A estátua e a província foram gravadas em %s." % str(inicial.get("nome", "planeta"))}


static func visitar_planeta(personagem: Dictionary, planeta_id: String) -> Dictionary:
	normalizar_personagem(personagem)
	var planeta := _planeta(personagem, planeta_id)
	if planeta.is_empty():
		return {"ok": false, "texto": "Planeta inválido."}
	var legado: Dictionary = planeta.get("legado", {})
	if legado.is_empty():
		return {"ok": true, "texto": "%s ainda não guarda um legado." % str(planeta.get("nome", "planeta"))}
	return {
		"ok": true,
		"texto": "%s guarda a estátua de %s e a %s." % [
			str(planeta.get("nome", "planeta")), str(legado.get("deus", "um Deus")),
			str(legado.get("provincia", "província")),
		],
		"legado": legado,
	}


static func bonus_cruzado(personagem: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	var estado := _estado(personagem)
	var rts: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
	var bonus_fe := 0.0
	if Rts.construcoes(personagem).size() >= 3:
		bonus_fe = 4.0
		estado["fe"] = _numero(estado.get("fe", 0.0)) + bonus_fe
		personagem["cosmos"] = estado
	var bonus_defesa := 0.0
	if _numero(estado.get("fe", 0.0)) >= 50.0:
		bonus_defesa = 2.0
		rts["bonus_defesa"] = _numero(rts.get("bonus_defesa", 0.0)) + bonus_defesa
		personagem["rts"] = rts
	return {"bonus_fe": bonus_fe, "bonus_defesa": bonus_defesa}
