# Marcos 54–57: profundidade da Fase 2.
# Muralhas, torres, portão, cerco, formações, avatar divino e diplomacia.
# A simulação é pura e persistida no mesmo save do personagem, sem quebrar
# os encontros de onda já existentes: os bônus entram no poder militar.
extends RefCounted

const Rts = preload("res://scripts/rts_system.gd")
const Mercado = preload("res://scripts/market_system.gd")
const LogSystem = preload("res://scripts/log_system.gd")

const ARQUIVO_DIPLOMACIA := "res://data/diplomacia.json"


static func carregar_dados(dados_rts: Dictionary = {}) -> Dictionary:
	return dados_rts if not dados_rts.is_empty() else Rts.carregar_dados()


static func carregar_diplomacia() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO_DIPLOMACIA, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/diplomacia.json")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("O arquivo data/diplomacia.json contém JSON inválido.")
	return {}


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func normalizar_personagem(personagem: Dictionary, dados_rts: Dictionary = {}) -> void:
	Rts.normalizar_personagem(personagem, carregar_dados(dados_rts))
	var estado := Rts.estado(personagem)
	estado["muralhas"] = maxi(0, int(estado.get("muralhas", 0)))
	estado["torres"] = maxi(0, int(estado.get("torres", 0)))
	var portao: Dictionary = estado.get("portao", {}) if estado.get("portao") is Dictionary else {}
	if portao.is_empty():
		portao = {"vida": 0.0, "max": 0.0, "aberto": true}
	portao["vida"] = maxf(0.0, _numero(portao.get("vida", 0.0)))
	portao["max"] = maxf(0.0, _numero(portao.get("max", 0.0)))
	portao["aberto"] = bool(portao.get("aberto", portao["vida"] <= 0.0))
	estado["portao"] = portao
	var cerco: Dictionary = estado.get("cerco", {}) if estado.get("cerco") is Dictionary else {}
	if cerco.is_empty():
		cerco = {"ativo": false, "tempo": 0, "suprimentos": 0.0}
	cerco["ativo"] = bool(cerco.get("ativo", false))
	cerco["tempo"] = maxi(0, int(cerco.get("tempo", 0)))
	cerco["suprimentos"] = maxf(0.0, _numero(cerco.get("suprimentos", 0.0)))
	estado["cerco"] = cerco
	var formacao := str(estado.get("formacao", "linha"))
	if not _formacoes(carregar_dados(dados_rts)).has(formacao):
		formacao = "linha"
	estado["formacao"] = formacao
	estado["ordem"] = str(estado.get("ordem", "segurar"))
	estado["bonus_ataque"] = _numero(estado.get("bonus_ataque", 0.0))
	estado["bonus_defesa"] = _numero(estado.get("bonus_defesa", 0.0))
	estado["bonus_torre"] = _numero(estado.get("bonus_torre", 0.0))
	var avatar: Dictionary = estado.get("avatar", {}) if estado.get("avatar") is Dictionary else {}
	if avatar.is_empty():
		avatar = {"ativo": false, "turnos": 0, "cooldown": 0, "dano": 0.0}
	avatar["ativo"] = bool(avatar.get("ativo", false))
	avatar["turnos"] = maxi(0, int(avatar.get("turnos", 0)))
	avatar["cooldown"] = maxi(0, int(avatar.get("cooldown", 0)))
	avatar["dano"] = maxf(0.0, _numero(avatar.get("dano", 0.0)))
	estado["avatar"] = avatar
	if not estado.get("alertas") is Array:
		estado["alertas"] = []
	personagem["rts"] = estado
	normalizar_diplomacia(personagem)


static func estado(personagem: Dictionary) -> Dictionary:
	return Rts.estado(personagem)


static func muralhas(personagem: Dictionary) -> int:
	return maxi(0, int(estado(personagem).get("muralhas", 0)))


static func torres(personagem: Dictionary) -> int:
	return maxi(0, int(estado(personagem).get("torres", 0)))


static func portao(personagem: Dictionary) -> Dictionary:
	return estado(personagem).get("portao", {})


static func cerco(personagem: Dictionary) -> Dictionary:
	return estado(personagem).get("cerco", {})


static func _pagar(personagem: Dictionary, custo: Dictionary) -> bool:
	if not Rts._pode_pagar(personagem, custo):
		return false
	Rts._pagar(personagem, custo)
	return true


static func _texto_custo(custo: Dictionary) -> String:
	return Rts.custo_texto({"custo": custo})


static func _alerta(personagem: Dictionary, texto: String) -> void:
	var e := estado(personagem)
	var alertas: Array = e.get("alertas", [])
	alertas.append(texto)
	while alertas.size() > 6:
		alertas.pop_front()
	e["alertas"] = alertas
	personagem["rts"] = e


static func construir_muralha(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var maximo := int(Rts.regra(d, "muralhas_max", 4.0))
	if int(e.get("muralhas", 0)) >= maximo:
		return {"ok": false, "texto": "As muralhas já cercam toda a província."}
	var modelo: Dictionary = d.get("muralha", {})
	var custo: Dictionary = modelo.get("custo", {})
	if not _pagar(personagem, custo):
		return {"ok": false, "texto": "Recursos insuficientes para a muralha."}
	e = estado(personagem)
	e["muralhas"] = int(e.get("muralhas", 0)) + 1
	e["bonus_defesa"] = _numero(e.get("bonus_defesa", 0.0)) + _numero(modelo.get("defesa", 4.0))
	personagem["rts"] = e
	_alerta(personagem, "Muralha erguida (%d/%d)." % [int(e["muralhas"]), maximo])
	LogSystem.registrar(personagem, "reino", "Ergueu uma muralha na província.")
	return {
		"ok": true,
		"texto": "Muralha erguida. Defesa da província: %d." % roundi(_numero(e.get("bonus_defesa", 0.0))),
	}


static func construir_torre(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var maximo := int(Rts.regra(d, "torres_max", 6.0))
	if int(e.get("torres", 0)) >= maximo:
		return {"ok": false, "texto": "Todas as torres já foram erguidas."}
	var modelo: Dictionary = d.get("torre", {})
	var custo: Dictionary = modelo.get("custo", {})
	if not _pagar(personagem, custo):
		return {"ok": false, "texto": "Recursos insuficientes para a torre."}
	e = estado(personagem)
	e["torres"] = int(e.get("torres", 0)) + 1
	e["bonus_torre"] = _numero(e.get("bonus_torre", 0.0)) + _numero(modelo.get("dano", 7.0))
	personagem["rts"] = e
	_alerta(personagem, "Torre erguida (%d/%d)." % [int(e["torres"]), maximo])
	LogSystem.registrar(personagem, "reino", "Ergueu uma torre de arqueiros.")
	return {
		"ok": true,
		"texto": "Torre erguida. Dano das torres: %d." % roundi(_numero(e.get("bonus_torre", 0.0))),
	}


static func construir_portao(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var portao_atual: Dictionary = e.get("portao", {})
	if _numero(portao_atual.get("max", 0.0)) > 0.0:
		return {"ok": false, "texto": "O portão já existe."}
	var modelo: Dictionary = d.get("portao", {})
	if not _pagar(personagem, modelo.get("custo", {})):
		return {"ok": false, "texto": "Recursos insuficientes para o portão."}
	var vida := _numero(modelo.get("vida", 100.0))
	e["portao"] = {"vida": vida, "max": vida, "aberto": false}
	personagem["rts"] = e
	_alerta(personagem, "O portão da província foi reforçado.")
	LogSystem.registrar(personagem, "reino", "Construiu o portão da província.")
	return {"ok": true, "texto": "Portão reforçado: %d de vida." % roundi(vida)}


static func abrir_portao(personagem: Dictionary, aberto: bool) -> Dictionary:
	normalizar_personagem(personagem)
	var e := estado(personagem)
	var portao_atual: Dictionary = e.get("portao", {})
	if _numero(portao_atual.get("max", 0.0)) <= 0.0:
		return {"ok": false, "texto": "A província ainda não tem portão."}
	if _numero(portao_atual.get("vida", 0.0)) <= 0.0 and not aberto:
		return {"ok": false, "texto": "O portão está destruído; é preciso repará-lo."}
	portao_atual["aberto"] = aberto
	e["portao"] = portao_atual
	personagem["rts"] = e
	if not aberto:
		e["bonus_defesa"] = _numero(e.get("bonus_defesa", 0.0)) + 2.0
		personagem["rts"] = e
	_alerta(personagem, "Portão %s." % ("aberto" if aberto else "fechado"))
	return {"ok": true, "texto": "O portão está %s." % ("aberto" if aberto else "fechado")}


static func reparar_portao(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var portao_atual: Dictionary = e.get("portao", {})
	if _numero(portao_atual.get("max", 0.0)) <= 0.0:
		return {"ok": false, "texto": "Não há portão para reparar."}
	if _numero(portao_atual.get("vida", 0.0)) >= _numero(portao_atual.get("max", 1.0)):
		return {"ok": false, "texto": "O portão já está intacto."}
	var custo := {"pedra": 12.0, "madeira": 8.0}
	if not _pagar(personagem, custo):
		return {"ok": false, "texto": "Recursos insuficientes para reparar o portão."}
	portao_atual["vida"] = _numero(portao_atual.get("max", 1.0))
	portao_atual["aberto"] = false
	e["portao"] = portao_atual
	personagem["rts"] = e
	_alerta(personagem, "O portão foi reparado.")
	return {"ok": true, "texto": "O portão foi reparado e fechado."}


static func iniciar_cerco(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var cerco_atual: Dictionary = e.get("cerco", {})
	if bool(cerco_atual.get("ativo", false)):
		return {"ok": false, "texto": "O cerco já está em andamento."}
	var modelo: Dictionary = d.get("aríete", {})
	if not _pagar(personagem, modelo.get("custo", {})):
		return {"ok": false, "texto": "Recursos insuficientes para o aríete."}
	cerco_atual = {
		"ativo": true,
		"tempo": int(Rts.regra(d, "cerco_tempo", 3.0)),
		"suprimentos": _numero(modelo.get("suprimentos", Rts.regra(d, "cerco_suprimentos", 15.0))),
	}
	e["cerco"] = cerco_atual
	personagem["rts"] = e
	_alerta(personagem, "O aríete avança contra o portão inimigo.")
	LogSystem.registrar(personagem, "reino", "Iniciou um cerco contra a fortaleza vizinha.")
	return {"ok": true, "texto": "Cerco iniciado: %d turnos e %d suprimentos." % [
		int(cerco_atual["tempo"]), roundi(float(cerco_atual["suprimentos"]))
	]}


static func avancar_cerco(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var cerco_atual: Dictionary = e.get("cerco", {})
	if not bool(cerco_atual.get("ativo", false)):
		return {"ok": false, "texto": "Não há cerco em andamento."}
	var custo_suprimento := 5.0
	if _numero(cerco_atual.get("suprimentos", 0.0)) < custo_suprimento:
		cerco_atual["ativo"] = false
		e["cerco"] = cerco_atual
		personagem["rts"] = e
		_alerta(personagem, "O cerco fracassou por falta de suprimentos.")
		return {"ok": false, "texto": "O cerco fracassou: os suprimentos acabaram."}
	cerco_atual["suprimentos"] = _numero(cerco_atual.get("suprimentos", 0.0)) - custo_suprimento
	cerco_atual["tempo"] = maxi(0, int(cerco_atual.get("tempo", 0)) - 1)
	if int(cerco_atual["tempo"]) <= 0:
		cerco_atual["ativo"] = false
		var modelo: Dictionary = d.get("aríete", {})
		var dano := _numero(modelo.get("dano_portao", 30.0))
		var portao_atual: Dictionary = e.get("portao", {})
		if _numero(portao_atual.get("max", 0.0)) <= 0.0:
			portao_atual = {"vida": 100.0, "max": 100.0, "aberto": false}
		portao_atual["vida"] = maxf(0.0, _numero(portao_atual.get("vida", 0.0)) - dano)
		if _numero(portao_atual["vida"]) <= 0.0:
			portao_atual["aberto"] = true
		e["portao"] = portao_atual
		e["cerco"] = cerco_atual
		personagem["rts"] = e
		var recompensa := {"ouro": 60.0, "comida": 30.0, "pedra": 20.0}
		Rts._receber(personagem, recompensa)
		var texto := "O aríete rompe o portão inimigo!" if _numero(portao_atual.get("vida", 0.0)) <= 0.0 \
			else "O aríete danifica o portão inimigo."
		_alerta(personagem, texto)
		LogSystem.registrar(personagem, "reino", texto)
		return {"ok": true, "rompeu": _numero(portao_atual.get("vida", 0.0)) <= 0.0, "texto": texto}
	e["cerco"] = cerco_atual
	personagem["rts"] = e
	_alerta(personagem, "O cerco avança: %d turno(s) restante(s)." % int(cerco_atual["tempo"]))
	return {"ok": true, "rompeu": false, "texto": "O cerco avança. Restam %d turno(s)." % int(cerco_atual["tempo"])}


static func alvo_mais_proximo(inimigos: Array, torre_x: float = 0.0, torre_y: float = 0.0) -> Dictionary:
	var alvo: Dictionary = {}
	var menor := INF
	for inimigo in inimigos:
		if not inimigo is Dictionary:
			continue
		var x := _numero(inimigo.get("x", 0.0))
		var y := _numero(inimigo.get("y", 0.0))
		var distancia := absf(x - torre_x) + absf(y - torre_y)
		if distancia < menor:
			menor = distancia
			alvo = inimigo
	return alvo


static func torre_atira(inimigos: Array, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	var alvo := alvo_mais_proximo(inimigos)
	if alvo.is_empty():
		return {"ok": false, "texto": "Não há alvos ao alcance das torres."}
	var dano := _numero(d.get("torre", {}).get("dano", 7.0))
	return {"ok": true, "alvo": alvo, "dano": dano, "texto": "A torre atira no alvo mais próximo."}


static func _formacoes(dados: Dictionary) -> Dictionary:
	return dados.get("formacoes", {})


static func aplicar_formacao(personagem: Dictionary, formacao: String, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var formacoes := _formacoes(d)
	if not formacoes.has(formacao):
		return {"ok": false, "texto": "Formação desconhecida."}
	var modelo: Dictionary = formacoes[formacao]
	var e := estado(personagem)
	e["formacao"] = formacao
	e["bonus_ataque"] = _numero(modelo.get("ataque", 0.0)) * 10.0
	e["bonus_defesa"] = _numero(modelo.get("defesa", 0.0)) * 10.0
	personagem["rts"] = e
	return {"ok": true, "texto": "Formação %s adotada." % str(modelo.get("nome", formacao))}


static func comandar(personagem: Dictionary, ordem: String) -> Dictionary:
	normalizar_personagem(personagem)
	var validas := ["avancar", "segurar", "atacar", "recuar"]
	if not validas.has(ordem):
		return {"ok": false, "texto": "Ordem desconhecida."}
	var e := estado(personagem)
	e["ordem"] = ordem
	match ordem:
		"avancar":
			e["bonus_ataque"] = _numero(e.get("bonus_ataque", 0.0)) + 2.0
		"segurar":
			e["bonus_defesa"] = _numero(e.get("bonus_defesa", 0.0)) + 2.0
		"atacar":
			e["bonus_ataque"] = _numero(e.get("bonus_ataque", 0.0)) + 3.0
			e["bonus_defesa"] = _numero(e.get("bonus_defesa", 0.0)) - 1.0
		"recuar":
			e["bonus_defesa"] = _numero(e.get("bonus_defesa", 0.0)) + 3.0
			e["bonus_ataque"] = _numero(e.get("bonus_ataque", 0.0)) - 2.0
	personagem["rts"] = e
	_alerta(personagem, "Ordem da província: %s." % ordem.capitalize())
	return {"ok": true, "texto": "Ordem %s transmitida ao exército." % ordem.capitalize()}


static func poder_defensivo(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var poder := Rts.poder_militar(personagem, d)
	poder += _numero(e.get("bonus_defesa", 0.0))
	poder += _numero(e.get("bonus_torre", 0.0)) * 2.0
	var portao_atual: Dictionary = e.get("portao", {})
	if _numero(portao_atual.get("max", 0.0)) > 0.0 and not bool(portao_atual.get("aberto", true)) \
		and _numero(portao_atual.get("vida", 0.0)) > 0.0:
		poder += 8.0
	var avatar: Dictionary = e.get("avatar", {})
	if bool(avatar.get("ativo", false)):
		poder += _numero(avatar.get("dano", 0.0))
	return poder


static func descer_avatar(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var avatar: Dictionary = e.get("avatar", {})
	if bool(avatar.get("ativo", false)):
		return {"ok": false, "texto": "O avatar já está no campo."}
	if int(avatar.get("cooldown", 0)) > 0:
		return {"ok": false, "texto": "O avatar ainda se recupera (%d turno(s))." % int(avatar["cooldown"])}
	var ascensao: Dictionary = personagem.get("ascensao", {}) if personagem.get("ascensao") is Dictionary else {}
	if not bool(ascensao.get("concluida", false)) and not bool(personagem.get("deus", false)):
		return {"ok": false, "texto": "Somente um Deus pode descer ao campo."}
	var modelo: Dictionary = d.get("avatar", {})
	var custo_fe := _numero(modelo.get("custo_fe", 20.0))
	var custo_ouro := roundi(_numero(modelo.get("custo_ouro", 60.0)))
	var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
	var fe := _numero(cosmos.get("fe", personagem.get("fe", 0.0)))
	if fe < custo_fe:
		return {"ok": false, "texto": "Fé insuficiente para descer o avatar."}
	if Mercado.ouro(personagem) < custo_ouro:
		return {"ok": false, "texto": "Ouro insuficiente para o ritual."}
	if not cosmos.is_empty():
		cosmos["fe"] = fe - custo_fe
		personagem["cosmos"] = cosmos
	Mercado.gastar_ouro(personagem, custo_ouro)
	avatar = {
		"ativo": true,
		"turnos": int(modelo.get("duracao", 3)),
		"cooldown": 0,
		"dano": _numero(modelo.get("dano_area", 18.0)),
	}
	e["avatar"] = avatar
	personagem["rts"] = e
	_alerta(personagem, "O avatar divino desce ao campo de batalha.")
	LogSystem.registrar(personagem, "reino", "Desceu ao campo como avatar divino.")
	return {"ok": true, "texto": "O avatar desce por %d turno(s)." % int(avatar["turnos"])}


static func poder_climatico(personagem: Dictionary, poder_id: String, dados: Dictionary = {}) -> Dictionary:
	var d := carregar_dados(dados)
	normalizar_personagem(personagem, d)
	var e := estado(personagem)
	var avatar: Dictionary = e.get("avatar", {})
	if not bool(avatar.get("ativo", false)):
		return {"ok": false, "texto": "Nenhum avatar está no campo."}
	var poderes: Array = d.get("avatar", {}).get("poderes", [])
	var poder: Dictionary = {}
	for entrada in poderes:
		if entrada is Dictionary and str(entrada.get("id", "")) == poder_id:
			poder = entrada
			break
	if poder.is_empty():
		return {"ok": false, "texto": "Poder climático desconhecido."}
	var custo := _numero(poder.get("custo", 0.0))
	var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
	var fe := _numero(cosmos.get("fe", personagem.get("fe", 0.0)))
	if fe < custo:
		return {"ok": false, "texto": "Fé insuficiente para o poder climático."}
	if not cosmos.is_empty():
		cosmos["fe"] = fe - custo
		personagem["cosmos"] = cosmos
	var dano := _numero(poder.get("dano", 8.0))
	avatar["dano"] = _numero(avatar.get("dano", 0.0)) + dano
	avatar["turnos"] = maxi(0, int(avatar.get("turnos", 0)) - 1)
	e["avatar"] = avatar
	personagem["rts"] = e
	_alerta(personagem, "%s atinge o campo inimigo." % str(poder.get("nome", poder_id)))
	return {"ok": true, "dano": dano, "texto": "%s causa %d de dano à onda inimiga." % [
		str(poder.get("nome", poder_id)), roundi(dano)
	]}


static func retornar_avatar(personagem: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	var e := estado(personagem)
	var avatar: Dictionary = e.get("avatar", {})
	if not bool(avatar.get("ativo", false)):
		return {"ok": false, "texto": "Nenhum avatar está no campo."}
	var cedo := int(avatar.get("turnos", 0)) > 0
	avatar["ativo"] = false
	avatar["turnos"] = 0
	avatar["dano"] = 0.0
	avatar["cooldown"] = 3
	e["avatar"] = avatar
	if cedo:
		# Risco de enfraquecimento: o Deus deixa o campo antes do ciclo completo.
		var unidades: Array = e.get("unidades", [])
		if not unidades.is_empty():
			unidades.pop_back()
		e["unidades"] = unidades
		personagem["rts"] = e
		_alerta(personagem, "O avatar retorna cedo; uma unidade se dispersa.")
		return {"ok": true, "cedo": true, "texto": "O avatar retorna cedo e uma unidade se dispersa."}
	personagem["rts"] = e
	return {"ok": true, "cedo": false, "texto": "O avatar retorna ao trono."}


# --- Marco 55: diplomacia entre deuses ---

static func normalizar_diplomacia(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_diplomacia()
	var estado_diplo: Dictionary = personagem.get("diplomacia", {}) if personagem.get("diplomacia") is Dictionary else {}
	var relacoes: Dictionary = estado_diplo.get("relacoes", {}) if estado_diplo.get("relacoes") is Dictionary else {}
	var iniciais: Dictionary = dados.get("relacoes_iniciais", {})
	for deus_id in iniciais:
		var base: Dictionary = iniciais[deus_id] if iniciais[deus_id] is Dictionary else {}
		var atual: Dictionary = relacoes.get(deus_id, {}) if relacoes.get(deus_id) is Dictionary else {}
		relacoes[deus_id] = {
			"favor": clampf(_numero(atual.get("favor", base.get("favor", 20.0))), -100.0, 100.0),
			"medo": clampf(_numero(atual.get("medo", base.get("medo", 0.0))), 0.0, 100.0),
			"confianca": clampf(_numero(atual.get("confianca", base.get("confianca", 20.0))), -100.0, 100.0),
			"estado": str(atual.get("estado", base.get("estado", "neutro"))),
		}
	estado_diplo["relacoes"] = relacoes
	estado_diplo["reputacao_global"] = clampf(_numero(estado_diplo.get("reputacao_global", 0.0)), -100.0, 100.0)
	personagem["diplomacia"] = estado_diplo


static func relacoes(personagem: Dictionary) -> Dictionary:
	normalizar_diplomacia(personagem)
	return personagem.get("diplomacia", {}).get("relacoes", {})


static func relacao(personagem: Dictionary, deus_id: String) -> Dictionary:
	return relacoes(personagem).get(deus_id, {})


static func deuses_lista() -> Array:
	var arquivo := FileAccess.open("res://data/deuses.json", FileAccess.READ)
	if arquivo == null:
		return []
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if not dados is Dictionary:
		return []
	return dados.get("deuses", [])


static func agir(personagem: Dictionary, deus_id: String, acao: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_diplomacia()
	normalizar_diplomacia(personagem, dados)
	var relacoes_atuais := relacoes(personagem)
	if not relacoes_atuais.has(deus_id):
		return {"ok": false, "texto": "Deus desconhecido nas relações."}
	var rel: Dictionary = relacoes_atuais[deus_id]
	var regras: Dictionary = dados.get("regras", {})
	var acao_modelo: Dictionary = dados.get("acoes", {}).get(acao, {})
	if acao_modelo.is_empty():
		return {"ok": false, "texto": "Ação diplomática desconhecida."}
	match acao:
		"alianca":
			if str(rel.get("estado", "neutro")) == "aliado":
				return {"ok": false, "texto": "Já existe uma aliança com este deus."}
			if str(rel.get("estado", "neutro")) == "guerra":
				return {"ok": false, "texto": "Não há aliança possível durante a guerra santa."}
			if _numero(rel.get("favor", 0.0)) < _numero(regras.get("favor_alianca", 40.0)):
				return {"ok": false, "texto": "Favor insuficiente para a aliança."}
			var custo_alianca := roundi(_numero(regras.get("custo_alianca_ouro", 100.0)))
			if not Mercado.gastar_ouro(personagem, custo_alianca):
				return {"ok": false, "texto": "Ouro insuficiente para selar a aliança."}
			rel["estado"] = "aliado"
		"tributo":
			var custo_tributo := roundi(_numero(regras.get("custo_tributo_ouro", 45.0)))
			if not Mercado.gastar_ouro(personagem, custo_tributo):
				return {"ok": false, "texto": "Ouro insuficiente para o tributo."}
		"ameaca":
			var chance := _numero(regras.get("ameaca_base", 0.55)) \
				+ (_numero(rel.get("medo", 0.0)) - _numero(rel.get("favor", 0.0))) * 0.01
			if float(absi(hash(deus_id + acao)) % 100) / 100.0 < clampf(chance, 0.1, 0.9):
				rel["medo"] = _numero(rel.get("medo", 0.0)) + 12.0
				rel["favor"] = _numero(rel.get("favor", 0.0)) - 10.0
			else:
				rel["estado"] = "guerra"
				rel["favor"] = _numero(rel.get("favor", 0.0)) - 25.0
				return {"ok": true, "texto": "A ameaça é rejeitada e o deus declara guerra."}
		"tregua":
			if str(rel.get("estado", "neutro")) != "guerra":
				return {"ok": false, "texto": "Não há guerra para encerrar."}
			var custo_tregua := roundi(_numero(regras.get("custo_tregua_ouro", 30.0)))
			if not Mercado.gastar_ouro(personagem, custo_tregua):
				return {"ok": false, "texto": "Ouro insuficiente para a trégua."}
			rel["estado"] = "tregua"
		"guerra_santa":
			if str(rel.get("estado", "neutro")) == "guerra":
				return {"ok": false, "texto": "A guerra santa já foi declarada."}
			if str(rel.get("estado", "neutro")) == "aliado":
				rel["favor"] = _numero(rel.get("favor", 0.0)) - _numero(regras.get("penalidade_quebra_favor", 40.0))
				var estado_diplo: Dictionary = personagem.get("diplomacia", {})
				estado_diplo["reputacao_global"] = _numero(estado_diplo.get("reputacao_global", 0.0)) \
					- _numero(regras.get("penalidade_guerra_global", 10.0))
				personagem["diplomacia"] = estado_diplo
			rel["estado"] = "guerra"
			for outro_id in relacoes_atuais:
				if outro_id == deus_id:
					continue
				var outro: Dictionary = relacoes_atuais[outro_id]
				outro["favor"] = _numero(outro.get("favor", 0.0)) - 5.0
	rel["favor"] = clampf(_numero(rel.get("favor", 0.0)) + _numero(acao_modelo.get("favor", 0.0)), -100.0, 100.0)
	rel["medo"] = clampf(_numero(rel.get("medo", 0.0)) + _numero(acao_modelo.get("medo", 0.0)), 0.0, 100.0)
	rel["confianca"] = clampf(_numero(rel.get("confianca", 0.0)) + _numero(acao_modelo.get("confianca", 0.0)), -100.0, 100.0)
	relacoes_atuais[deus_id] = rel
	var estado_atual: Dictionary = personagem.get("diplomacia", {})
	estado_atual["relacoes"] = relacoes_atuais
	personagem["diplomacia"] = estado_atual
	LogSystem.registrar(personagem, "reino", "Diplomacia com %s: %s." % [deus_id, acao])
	return {"ok": true, "texto": str(acao_modelo.get("texto", "Ação diplomática concluída.")), "relacao": rel}


static func pode_atacar(personagem: Dictionary, deus_id: String) -> bool:
	return str(relacao(personagem, deus_id).get("estado", "neutro")) != "aliado"


static func status_diplomatico(personagem: Dictionary) -> String:
	var linhas: PackedStringArray = []
	for deus in deuses_lista():
		if not deus is Dictionary:
			continue
		var deus_id := str(deus.get("id", ""))
		var rel := relacao(personagem, deus_id)
		if rel.is_empty():
			continue
		linhas.append("%s — favor %d, medo %d, confiança %d (%s)" % [
			str(deus.get("nome", deus_id)), roundi(_numero(rel.get("favor", 0.0))),
			roundi(_numero(rel.get("medo", 0.0))), roundi(_numero(rel.get("confianca", 0.0))),
			str(rel.get("estado", "neutro")),
		])
	return "\n".join(linhas)


static func minimapa(personagem: Dictionary) -> Array:
	normalizar_personagem(personagem)
	var grade: Array = []
	for y in 8:
		var linha: Array = []
		for x in 8:
			linha.append("·")
		grade.append(linha)
	grade[4][4] = "C"
	var e := estado(personagem)
	var mura := int(e.get("muralhas", 0))
	for i in mura:
		grade[3][2 + i] = "▓"
	var torres_qtd := int(e.get("torres", 0))
	for i in torres_qtd:
		grade[2 + (i % 2)][1 + i] = "T"
	var portao_atual: Dictionary = e.get("portao", {})
	if _numero(portao_atual.get("max", 0.0)) > 0.0:
		grade[5][4] = "P" if not bool(portao_atual.get("aberto", true)) else "p"
	var unidades: Array = e.get("unidades", [])
	for i in mini(unidades.size(), 8):
		grade[6][i + 1] = "u"
	var onda := int(e.get("onda", 0))
	if onda < 20:
		grade[1][6] = "E"
	return grade
