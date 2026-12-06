# Marco 74: missões e eventos dinâmicos.
# Os eventos nascem de condições reais (recurso baixo, onda ativa, planeta
# doente, templo, cometa). Cada escolha cobra um custo, aplica consequências,
# entra no histórico e expira se o prazo passar.
extends RefCounted

const ARQUIVO := "res://data/eventos_dinamicos.json"
const Mercado = preload("res://scripts/market_system.gd")


static func carregar_dados() -> Dictionary:
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	return dados if dados is Dictionary else {}


static func _numero(valor: Variant, padrao: float = 0.0) -> float:
	if valor is int or valor is float:
		return float(valor)
	return padrao


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var estado: Dictionary = personagem.get("eventos_dinamicos", {}) if personagem.get("eventos_dinamicos") is Dictionary else {}
	estado["ativos"] = estado.get("ativos", []) if estado.get("ativos") is Array else []
	estado["historico"] = estado.get("historico", []) if estado.get("historico") is Array else []
	estado["ultima_geracao"] = _numero(estado.get("ultima_geracao", 0.0))
	estado["ultimos_efeitos"] = estado.get("ultimos_efeitos", {}) if estado.get("ultimos_efeitos") is Dictionary else {}
	estado["reputacao"] = _numero(estado.get("reputacao", 0.0))
	personagem["eventos_dinamicos"] = estado


static func _modelo(dados: Dictionary, modelo_id: String) -> Dictionary:
	for entrada in dados.get("eventos", []):
		if entrada is Dictionary and str(entrada.get("id", "")) == modelo_id:
			return entrada
	return {}


static func _contexto_recurso(personagem: Dictionary, contexto: Dictionary, recurso: String) -> float:
	if contexto.has(recurso):
		return _numero(contexto.get(recurso, 0.0))
	if recurso == "ouro":
		return float(Mercado.ouro(personagem))
	if recurso == "fe":
		var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
		return _numero(cosmos.get("fe", 0.0))
	var rts: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
	var recursos: Dictionary = rts.get("recursos", {}) if rts.get("recursos") is Dictionary else {}
	return _numero(recursos.get(recurso, 0.0))


static func _condicao_ok(personagem: Dictionary, modelo: Dictionary, contexto: Dictionary) -> bool:
	var condicao: Dictionary = modelo.get("condicao", {}) if modelo.get("condicao") is Dictionary else {}
	var tipo := str(condicao.get("tipo", ""))
	var limiar := _numero(condicao.get("limiar", 0.0))
	match tipo:
		"recurso_baixo":
			return _contexto_recurso(personagem, contexto, str(condicao.get("recurso", ""))) < limiar
		"onda_ativa":
			if contexto.has("onda"):
				return bool(contexto.get("onda", false))
			var rts: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
			var onda: Variant = rts.get("onda", {})
			return onda is Dictionary and not (onda as Dictionary).is_empty()
		"planeta_doente":
			if contexto.has("vida_planeta"):
				return _numero(contexto.get("vida_planeta", 100.0)) < limiar
			var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
			for planeta in cosmos.get("planetas", []):
				if planeta is Dictionary and not bool(planeta.get("destruido", false)) \
					and _numero(planeta.get("vida", 100.0)) < limiar:
					return true
			return false
		"templo_existe":
			if contexto.has("templos"):
				return _numero(contexto.get("templos", 0.0)) >= limiar
			var cosmos_t: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
			for planeta in cosmos_t.get("planetas", []):
				if planeta is Dictionary and int(planeta.get("templos", 0)) >= int(limiar):
					return true
			return false
		"cometa_proximo":
			if contexto.has("cometa"):
				return bool(contexto.get("cometa", false))
			var furia: Dictionary = personagem.get("furia", {}) if personagem.get("furia") is Dictionary else {}
			return bool(furia.get("cometa_ativo", false))
	return false


static func gerar(personagem: Dictionary, contexto: Dictionary = {}, agora: float = 0.0,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if agora <= 0.0:
		agora = Time.get_unix_time_from_system()
	var estado: Dictionary = personagem["eventos_dinamicos"]
	var limite := int(dados.get("limites", {}).get("ativos_max", 4))
	if estado["ativos"].size() >= limite:
		return {"ok": false, "texto": "Já há eventos demais em andamento."}
	var ativos: Array = estado["ativos"]
	for modelo in dados.get("eventos", []):
		if not modelo is Dictionary:
			continue
		var modelo_id := str(modelo.get("id", ""))
		var repetido := false
		for ativo in ativos:
			if ativo is Dictionary and str(ativo.get("modelo", "")) == modelo_id:
				repetido = true
				break
		if repetido or not _condicao_ok(personagem, modelo, contexto):
			continue
		var evento := {
			"id": "evento_%d" % (int(estado["historico"].size()) + ativos.size() + 1),
			"modelo": modelo_id, "nome": str(modelo.get("nome", modelo_id)),
			"texto": str(modelo.get("texto", "")), "criado_em": agora,
			"expira_em": agora + _numero(modelo.get("prazo_horas", 6.0)) * 3600.0,
			"escolhas": [], "estado": "ativo",
		}
		for escolha in modelo.get("escolhas", []):
			if escolha is Dictionary:
				evento["escolhas"].append(str(escolha.get("id", "")))
		ativos.append(evento)
		estado["ativos"] = ativos
		estado["ultima_geracao"] = agora
		personagem["eventos_dinamicos"] = estado
		return {"ok": true, "evento": evento, "texto": "Novo evento: %s" % evento["nome"]}
	return {"ok": false, "texto": "Nenhuma condição gerou um evento agora."}


static func _gastar(personagem: Dictionary, custo: Dictionary) -> bool:
	for chave in custo:
		var valor := _numero(custo[chave], 0.0)
		if valor <= 0.0:
			continue
		if chave == "ouro":
			if not Mercado.gastar_ouro(personagem, roundi(valor)):
				return false
		elif chave == "fe":
			var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
			if _numero(cosmos.get("fe", 0.0)) < valor:
				return false
			cosmos["fe"] = _numero(cosmos.get("fe", 0.0)) - valor
			personagem["cosmos"] = cosmos
		else:
			var rts: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
			var recursos: Dictionary = rts.get("recursos", {}) if rts.get("recursos") is Dictionary else {}
			if _numero(recursos.get(chave, 0.0)) < valor:
				return false
			recursos[chave] = _numero(recursos.get(chave, 0.0)) - valor
			rts["recursos"] = recursos
			personagem["rts"] = rts
	return true


static func _aplicar_efeito(personagem: Dictionary, efeito: Dictionary) -> void:
	var estado: Dictionary = personagem["eventos_dinamicos"]
	var acumulado: Dictionary = estado.get("ultimos_efeitos", {})
	for chave in efeito:
		var valor := _numero(efeito[chave], 0.0)
		acumulado[chave] = _numero(acumulado.get(chave, 0.0)) + valor
		if chave == "ouro":
			Mercado.adicionar_ouro(personagem, roundi(valor))
		elif chave == "fe":
			var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
			cosmos["fe"] = maxf(0.0, _numero(cosmos.get("fe", 0.0)) + valor)
			personagem["cosmos"] = cosmos
		elif chave in ["comida", "pedra", "madeira"]:
			var rts: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
			var recursos: Dictionary = rts.get("recursos", {}) if rts.get("recursos") is Dictionary else {}
			recursos[chave] = maxf(0.0, _numero(recursos.get(chave, 0.0)) + valor)
			rts["recursos"] = recursos
			personagem["rts"] = rts
		elif chave == "gloria":
			personagem["gloria"] = maxi(0, int(personagem.get("gloria", 0)) + roundi(valor))
		elif chave == "reputacao":
			estado["reputacao"] = _numero(estado.get("reputacao", 0.0)) + valor
		elif chave == "felicidade":
			var vivo: Dictionary = personagem.get("mundo_vivo", {}) if personagem.get("mundo_vivo") is Dictionary else {}
			vivo["felicidade"] = clampf(_numero(vivo.get("felicidade", 50.0)) + valor, 0.0, 100.0)
			personagem["mundo_vivo"] = vivo
		elif chave == "defesa":
			var rts_d: Dictionary = personagem.get("rts", {}) if personagem.get("rts") is Dictionary else {}
			rts_d["bonus_defesa"] = maxf(0.0, _numero(rts_d.get("bonus_defesa", 0.0)) + valor)
			personagem["rts"] = rts_d
		elif chave == "vida_planeta":
			_ajustar_planeta(personagem, "vida", valor)
		elif chave == "populacao_planeta":
			_ajustar_planeta(personagem, "populacao", valor)
	estado["ultimos_efeitos"] = acumulado
	personagem["eventos_dinamicos"] = estado


static func _ajustar_planeta(personagem: Dictionary, chave: String, delta: float) -> void:
	var cosmos: Dictionary = personagem.get("cosmos", {}) if personagem.get("cosmos") is Dictionary else {}
	for planeta in cosmos.get("planetas", []):
		if planeta is Dictionary and not bool(planeta.get("destruido", false)):
			planeta[chave] = maxf(0.0, _numero(planeta.get(chave, 0.0)) + delta)
			if chave == "vida":
				planeta[chave] = minf(100.0, _numero(planeta.get(chave, 0.0)))
			personagem["cosmos"] = cosmos
			return


static func escolher(personagem: Dictionary, evento_id: String, escolha_id: String,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["eventos_dinamicos"]
	var ativos: Array = estado["ativos"]
	for i in ativos.size():
		var evento: Dictionary = ativos[i]
		if str(evento.get("id", "")) != evento_id:
			continue
		var modelo := _modelo(dados, str(evento.get("modelo", "")))
		for escolha in modelo.get("escolhas", []):
			if not escolha is Dictionary or str(escolha.get("id", "")) != escolha_id:
				continue
			var custo: Dictionary = escolha.get("custo", {}) if escolha.get("custo") is Dictionary else {}
			if not _gastar(personagem, custo):
				return {"ok": false, "texto": "Recursos insuficientes para esta escolha."}
			var efeito: Dictionary = escolha.get("efeito", {}) if escolha.get("efeito") is Dictionary else {}
			_aplicar_efeito(personagem, efeito)
			ativos.remove_at(i)
			estado["ativos"] = ativos
			var historico: Array = estado["historico"]
			historico.push_front({
				"id": evento_id, "modelo": evento.get("modelo", ""), "nome": evento.get("nome", ""),
				"escolha": escolha_id, "texto": str(escolha.get("texto", "")),
				"efeito": efeito, "estado": "resolvido", "em": Time.get_unix_time_from_system(),
			})
			while historico.size() > int(dados.get("limites", {}).get("historico_max", 40)):
				historico.pop_back()
			estado["historico"] = historico
			personagem["eventos_dinamicos"] = estado
			var recompensa: Dictionary = dados.get("recompensas", {})
			Mercado.adicionar_ouro(personagem, 0)
			personagem["gloria"] = maxi(0, int(personagem.get("gloria", 0)) + int(recompensa.get("conclusao_gloria", 0)))
			return {
				"ok": true, "evento": evento_id, "escolha": escolha_id,
				"efeito": efeito, "texto": "Escolha registrada: %s" % str(escolha.get("texto", ""))
			}
		return {"ok": false, "texto": "Escolha inválida para este evento."}
	return {"ok": false, "texto": "Evento não encontrado."}


static func expirar(personagem: Dictionary, agora: float = 0.0, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if agora <= 0.0:
		agora = Time.get_unix_time_from_system()
	var estado: Dictionary = personagem["eventos_dinamicos"]
	var restantes: Array = []
	var expirados := 0
	for evento in estado["ativos"]:
		if not evento is Dictionary:
			continue
		if _numero(evento.get("expira_em", 0.0)) <= agora:
			expirados += 1
			var historico: Array = estado["historico"]
			historico.push_front({
				"id": evento.get("id", ""), "modelo": evento.get("modelo", ""),
				"nome": evento.get("nome", ""), "escolha": "", "estado": "expirado", "em": agora,
			})
			estado["historico"] = historico
			var vivo: Dictionary = personagem.get("mundo_vivo", {}) if personagem.get("mundo_vivo") is Dictionary else {}
			vivo["felicidade"] = clampf(_numero(vivo.get("felicidade", 50.0)) - 5.0, 0.0, 100.0)
			personagem["mundo_vivo"] = vivo
		else:
			restantes.append(evento)
	estado["ativos"] = restantes
	personagem["eventos_dinamicos"] = estado
	return {"ok": true, "expirados": expirados, "texto": "%d evento(s) expiraram." % expirados}


static func texto_painel(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["eventos_dinamicos"]
	var linhas: PackedStringArray = []
	linhas.append("Eventos ativos: %d | Resolvidos: %d | Reputação: %d" % [
		estado["ativos"].size(), estado["historico"].size(),
		roundi(_numero(estado.get("reputacao", 0.0))),
	])
	for evento in estado["ativos"]:
		if evento is Dictionary:
			linhas.append("• %s — %s" % [str(evento.get("nome", "")), str(evento.get("texto", ""))])
	if not estado["historico"].is_empty():
		var ultimo: Dictionary = estado["historico"][0]
		linhas.append("Último: %s (%s)" % [str(ultimo.get("nome", "")), str(ultimo.get("estado", ""))])
	return "\n".join(linhas)
