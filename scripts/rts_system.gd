# Marcos 48–53: fundação do modo RTS da Fase 2.
# A província do Deus tem recursos, construções, unidades e ondas inimigas.
# É uma simulação pura e determinística para poder ser testada headless; a
# cena do Conselho de Guerra é a camada visual por cima dela.
extends RefCounted

const ARQUIVO := "res://data/rts.json"
const LogSystem = preload("res://scripts/log_system.gd")

const RECURSOS := ["madeira", "pedra", "comida", "ouro"]


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/rts.json")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("O arquivo data/rts.json contém JSON inválido.")
	return {}


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var estado: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
	if estado.is_empty():
		estado = {"recursos": {}, "construcoes": [], "unidades": [], "onda": 0, "ciclos": 0}
	var iniciais: Dictionary = dados.get("recursos_iniciais", {})
	if not estado.get("recursos") is Dictionary:
		estado["recursos"] = {}
	for recurso in RECURSOS:
		estado["recursos"][recurso] = maxf(
			0.0, _numero(estado["recursos"].get(recurso, iniciais.get(recurso, 0.0)))
		)
	if not estado.get("construcoes") is Array:
		estado["construcoes"] = []
	if not estado.get("unidades") is Array:
		estado["unidades"] = []
	estado["onda"] = maxi(0, int(estado.get("onda", 0)))
	estado["ciclos"] = maxi(0, int(estado.get("ciclos", 0)))
	personagem["rts"] = estado


static func estado(personagem: Dictionary) -> Dictionary:
	return personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}


static func recursos_atuais(personagem: Dictionary) -> Dictionary:
	return estado(personagem).get("recursos", {})


static func construcoes(personagem: Dictionary) -> Array:
	return estado(personagem).get("construcoes", [])


static func unidades(personagem: Dictionary) -> Array:
	return estado(personagem).get("unidades", [])


static func template(dados: Dictionary, lista: String, tipo_id: String) -> Dictionary:
	for entrada in dados.get(lista, []):
		if entrada is Dictionary and str(entrada.get("id", "")) == tipo_id:
			return entrada
	return {}


static func custo_texto(tipo: Dictionary) -> String:
	var partes: PackedStringArray = []
	var custo: Dictionary = tipo.get("custo", {})
	for recurso in RECURSOS:
		if custo.has(recurso):
			partes.append("%s %d" % [str(recurso).capitalize(), roundi(_numero(custo[recurso]))])
	return ", ".join(partes)


static func _pode_pagar(personagem: Dictionary, custo: Dictionary) -> bool:
	var atuais := recursos_atuais(personagem)
	for recurso in custo:
		if _numero(atuais.get(recurso, 0.0)) < _numero(custo[recurso]):
			return false
	return true


static func _pagar(personagem: Dictionary, custo: Dictionary) -> void:
	var e := estado(personagem)
	var atuais: Dictionary = e.get("recursos", {})
	for recurso in custo:
		atuais[recurso] = maxf(0.0, _numero(atuais.get(recurso, 0.0)) - _numero(custo[recurso]))
	e["recursos"] = atuais
	personagem["rts"] = e


static func _receber(personagem: Dictionary, ganho: Dictionary) -> void:
	var e := estado(personagem)
	var atuais: Dictionary = e.get("recursos", {})
	for recurso in ganho:
		atuais[recurso] = _numero(atuais.get(recurso, 0.0)) + _numero(ganho[recurso])
	e["recursos"] = atuais
	personagem["rts"] = e


static func construir(personagem: Dictionary, tipo_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var modelo := template(dados, "construcoes", tipo_id)
	if modelo.is_empty():
		return {"ok": false, "texto": "Construção desconhecida."}
	var lista := construcoes(personagem)
	if lista.size() >= int(regra(dados, "limite_construcoes", 8.0)):
		return {"ok": false, "texto": "A província já atingiu o limite de construções."}
	var custo: Dictionary = modelo.get("custo", {})
	if not _pode_pagar(personagem, custo):
		return {"ok": false, "texto": "Recursos insuficientes para a construção."}
	_pagar(personagem, custo)
	var e := estado(personagem)
	e["construcoes"].append({"tipo": tipo_id, "nome": str(modelo.get("nome", tipo_id))})
	personagem["rts"] = e
	LogSystem.registrar(personagem, "reino", "Construiu %s na província." % str(modelo.get("nome", tipo_id)))
	return {"ok": true, "texto": "%s concluída na província." % str(modelo.get("nome", tipo_id))}


static func recrutar(personagem: Dictionary, tipo_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var modelo := template(dados, "unidades", tipo_id)
	if modelo.is_empty():
		return {"ok": false, "texto": "Unidade desconhecida."}
	var lista := unidades(personagem)
	if lista.size() >= int(regra(dados, "limite_unidades", 12.0)):
		return {"ok": false, "texto": "O exército já atingiu o limite de unidades."}
	var custo: Dictionary = modelo.get("custo", {})
	if not _pode_pagar(personagem, custo):
		return {"ok": false, "texto": "Recursos insuficientes para recrutar."}
	_pagar(personagem, custo)
	var e := estado(personagem)
	e["unidades"].append({"tipo": tipo_id, "nome": str(modelo.get("nome", tipo_id))})
	personagem["rts"] = e
	LogSystem.registrar(personagem, "reino", "Recrutou %s na província." % str(modelo.get("nome", tipo_id)))
	return {"ok": true, "texto": "%s entrou no exército." % str(modelo.get("nome", tipo_id))}


static func poder_militar(personagem: Dictionary, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var poder := regra(dados, "poder_base", 4.0)
	for unidade in unidades(personagem):
		if not unidade is Dictionary:
			continue
		var modelo := template(dados, "unidades", str(unidade.get("tipo", "")))
		poder += _numero(modelo.get("ataque", 0.0)) + _numero(modelo.get("vida", 0.0)) * 0.05
	for construcao in construcoes(personagem):
		if not construcao is Dictionary:
			continue
		var modelo := template(dados, "construcoes", str(construcao.get("tipo", "")))
		poder += _numero(modelo.get("defesa", 0.0)) + _numero(modelo.get("bonus_ataque", 0.0))
	# Marcos 54–56: muralhas, torres, formações e avatar entram no poder.
	var estado_atual := estado(personagem)
	poder += _numero(estado_atual.get("bonus_ataque", 0.0))
	poder += _numero(estado_atual.get("bonus_defesa", 0.0))
	poder += _numero(estado_atual.get("bonus_torre", 0.0)) * 1.5
	var avatar: Dictionary = estado_atual.get("avatar", {}) if estado_atual.get("avatar") is Dictionary else {}
	if bool(avatar.get("ativo", false)):
		poder += _numero(avatar.get("dano", 0.0))
	return poder


static func onda_atual(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var indice := int(estado(personagem).get("onda", 0))
	var ondas: Array = dados.get("ondas", [])
	if indice < 0 or indice >= ondas.size():
		return {}
	return ondas[indice] if ondas[indice] is Dictionary else {}


static func resumo_onda(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var onda := onda_atual(personagem, dados)
	if onda.is_empty():
		var textos: Dictionary = dados.get("textos", {})
		return str(textos.get("paz", "A província está em paz."))
	return "Onda %d — %d inimigos, poder %d. %s" % [
		int(onda.get("numero", 0)), int(onda.get("inimigos", 0)),
		roundi(_numero(onda.get("poder", 0.0))), str(onda.get("texto", "")),
	]


static func produzir(personagem: Dictionary, ciclos: int = 1, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var ganho := {}
	for construcao in construcoes(personagem):
		if not construcao is Dictionary:
			continue
		var modelo := template(dados, "construcoes", str(construcao.get("tipo", "")))
		var producao: Dictionary = modelo.get("producao", {})
		for recurso in producao:
			ganho[recurso] = _numero(ganho.get(recurso, 0.0)) + _numero(producao[recurso]) * maxi(0, ciclos)
	if not ganho.is_empty():
		_receber(personagem, ganho)
	var e := estado(personagem)
	e["ciclos"] = int(e.get("ciclos", 0)) + maxi(0, ciclos)
	personagem["rts"] = e
	return {"ok": not ganho.is_empty(), "ganho": ganho}


static func defender(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var onda := onda_atual(personagem, dados)
	if onda.is_empty():
		return {"ok": false, "vitoria": false, "texto": "Não há onda inimiga no momento."}
	var poder := poder_militar(personagem, dados)
	var poder_inimigo := _numero(onda.get("poder", 0.0))
	var vitoria := poder >= poder_inimigo
	var e := estado(personagem)
	if vitoria:
		var recompensa: Dictionary = onda.get("recompensa", {})
		_receber(personagem, recompensa)
		e = estado(personagem)
		e["onda"] = int(e.get("onda", 0)) + 1
		personagem["rts"] = e
		LogSystem.registrar(
			personagem, "reino",
			"Defendeu a província da onda %d com poder %d." % [int(onda.get("numero", 0)), roundi(poder)]
		)
		return {
			"ok": true, "vitoria": true,
			"texto": "A província resistiu! Poder %d contra %d. Recompensa recebida." % [
				roundi(poder), roundi(poder_inimigo)
			],
			"recompensa": recompensa,
		}
	# Derrota: perde parte das unidades, mas a província não é apagada.
	var perda := maxi(1, roundi(unidades(personagem).size() * regra(dados, "perda_fracao_derrota", 0.34)))
	for i in perda:
		if e["unidades"].is_empty():
			break
		e["unidades"].pop_back()
	personagem["rts"] = e
	LogSystem.registrar(
		personagem, "reino",
		"Perdeu a defesa da onda %d e %d unidade(s)." % [int(onda.get("numero", 0)), perda]
	)
	return {
		"ok": true, "vitoria": false,
		"texto": "A província caiu: poder %d contra %d. %d unidade(s) perdida(s)." % [
			roundi(poder), roundi(poder_inimigo), perda
		],
		"perdas": perda,
	}


static func resumo_recursos(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var atuais := recursos_atuais(personagem)
	var partes: PackedStringArray = []
	for recurso in dados.get("recursos", []):
		if not recurso is Dictionary:
			continue
		var id := str(recurso.get("id", ""))
		partes.append("%s: %d" % [str(recurso.get("nome", id)), roundi(_numero(atuais.get(id, 0.0)))])
	return "  |  ".join(partes)


static func texto_painel(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var linhas: PackedStringArray = []
	linhas.append(resumo_recursos(personagem, dados))
	linhas.append("Poder militar: %d" % roundi(poder_militar(personagem, dados)))
	linhas.append(resumo_onda(personagem, dados))
	linhas.append("Construções: %d/%d  |  Unidades: %d/%d" % [
		construcoes(personagem).size(), roundi(regra(dados, "limite_construcoes", 8.0)),
		unidades(personagem).size(), roundi(regra(dados, "limite_unidades", 12.0)),
	])
	return "\n".join(linhas)
