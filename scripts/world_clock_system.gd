# Marco 72: clima, ciclo de dia/noite e estações.
# O relógio é persistido no save. O clima regional é determinístico por
# região/dia/bloco de horas, então dois carregamentos do mesmo save veem o
# mesmo tempo. Os fatores alimentam coleta, combate, NPCs e HUD.
extends RefCounted

const ARQUIVO := "res://data/mundo_vivo.json"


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


static func _regras(dados: Dictionary) -> Dictionary:
	return dados.get("relogio", {}) if dados.get("relogio") is Dictionary else {}


static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	var regras := _regras(dados)
	var mundo: Dictionary = personagem.get("mundo", {}) if personagem.get("mundo") is Dictionary else {}
	mundo["tempo"] = fposmod(_numero(mundo.get("tempo", regras.get("hora_inicial", 7.0))), 24.0)
	mundo["dia"] = maxi(1, int(mundo.get("dia", 1)))
	mundo["clima"] = str(mundo.get("clima", "limpo"))
	mundo["regiao"] = str(mundo.get("regiao", ""))
	mundo["previsao"] = mundo.get("previsao", []) if mundo.get("previsao") is Array else []
	mundo["historico"] = mundo.get("historico", []) if mundo.get("historico") is Array else []
	mundo["estacao"] = estacao_para_dia(int(mundo["dia"]), dados)
	personagem["mundo"] = mundo


static func estacao_para_dia(dia: int, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var regras := _regras(dados)
	var estacoes: Array = regras.get("estacoes", ["primavera", "verao", "outono", "inverno"])
	if estacoes.is_empty():
		return "primavera"
	var por_estacao := maxi(1, int(regras.get("dias_por_estacao", 28)))
	var indice := int(floor((maxi(1, dia) - 1) / por_estacao)) % estacoes.size()
	return str(estacoes[indice])


static func periodo(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var regras := _regras(dados)
	var hora := _numero(personagem["mundo"].get("tempo", 7.0))
	var amanhecer := _numero(regras.get("amanhecer", 6.0))
	var anoitecer := _numero(regras.get("anoitecer", 19.0))
	if hora < amanhecer:
		return "madrugada"
	if hora < 12.0:
		return "manha"
	if hora < anoitecer:
		return "tarde"
	return "noite"


static func _clima_para(personagem: Dictionary, regiao: String, dados: Dictionary) -> String:
	var mapa: Dictionary = dados.get("biomas_clima", {})
	var opcoes: Array = mapa.get(regiao, mapa.get("planicie", ["limpo"])) if mapa.get(regiao, mapa.get("planicie")) is Array else ["limpo"]
	if opcoes.is_empty():
		return "limpo"
	var regras := _regras(dados)
	var hora := _numero(personagem["mundo"].get("tempo", 7.0))
	var dia := int(personagem["mundo"].get("dia", 1))
	var bloco := int(floor(hora / 3.0))
	var semente := absi(hash("%s:%d:%d" % [regiao, dia, bloco]))
	return str(opcoes[semente % opcoes.size()])


static func _gerar_previsao(personagem: Dictionary, regiao: String, dados: Dictionary) -> Array:
	var previsao: Array = []
	var hora := _numero(personagem["mundo"].get("tempo", 7.0))
	var dia := int(personagem["mundo"].get("dia", 1))
	for i in 3:
		var horas := hora + 3.0 * (i + 1)
		var dia_prev := dia + int(floor(horas / 24.0))
		var copia := personagem.duplicate(true)
		copia["mundo"]["tempo"] = fposmod(horas, 24.0)
		copia["mundo"]["dia"] = dia_prev
		previsao.append({
			"em_horas": 3.0 * (i + 1), "dia": dia_prev,
			"clima": _clima_para(copia, regiao, dados),
		})
	return previsao


static func avancar(personagem: Dictionary, segundos: float, regiao: String = "",
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var regras := _regras(dados)
	var mundo: Dictionary = personagem["mundo"]
	var horas := segundos * _numero(regras.get("horas_por_segundo", 0.02))
	if horas <= 0.0:
		horas = 0.0
	var hora_antiga := _numero(mundo.get("tempo", 7.0))
	var dia_antigo := int(mundo.get("dia", 1))
	mundo["tempo"] = fposmod(hora_antiga + horas, 24.0)
	var dias_passados := int(floor((hora_antiga + horas) / 24.0))
	mundo["dia"] = dia_antigo + dias_passados
	var estacao_antiga := str(mundo.get("estacao", ""))
	mundo["estacao"] = estacao_para_dia(int(mundo["dia"]), dados)
	if not regiao.is_empty():
		mundo["regiao"] = regiao
	var regiao_atual := str(mundo.get("regiao", "planicie"))
	if regiao_atual.is_empty():
		regiao_atual = "planicie"
	if horas > 0.0 and (int(hora_antiga / 3.0) != int(_numero(mundo["tempo"]) / 3.0) or dias_passados > 0):
		mundo["clima"] = _clima_para(personagem, regiao_atual, dados)
	mundo["previsao"] = _gerar_previsao(personagem, regiao_atual, dados)
	if estacao_antiga != str(mundo["estacao"]):
		var historico: Array = mundo.get("historico", [])
		historico.push_front({"texto": "A estação vira %s." % str(mundo["estacao"]), "dia": int(mundo["dia"])})
		while historico.size() > 30:
			historico.pop_back()
		mundo["historico"] = historico
	personagem["mundo"] = mundo
	return {
		"ok": true, "tempo": mundo["tempo"], "dia": mundo["dia"],
		"estacao": mundo["estacao"], "clima": mundo["clima"],
		"periodo": periodo(personagem, dados),
		"virou_dia": dias_passados > 0,
	}


static func definir_clima(personagem: Dictionary, clima: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not dados.get("climas", {}).has(clima):
		return {"ok": false, "texto": "Clima desconhecido."}
	personagem["mundo"]["clima"] = clima
	return {"ok": true, "clima": clima, "texto": "O clima agora é %s." % str(dados["climas"][clima].get("nome", clima))}


static func _modelo_clima(personagem: Dictionary, dados: Dictionary) -> Dictionary:
	var clima := str(personagem["mundo"].get("clima", "limpo"))
	return dados.get("climas", {}).get(clima, {}) if dados.get("climas", {}).get(clima) is Dictionary else {}


static func fator_noite(personagem: Dictionary, dados: Dictionary = {}) -> float:
	var p := periodo(personagem, dados)
	return 1.0 if p in ["manha", "tarde"] else (0.82 if p == "noite" else 0.7)


static func fator_coleta(personagem: Dictionary, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var modelo := _modelo_clima(personagem, dados)
	return clampf(_numero(modelo.get("coleta", 1.0)) * fator_noite(personagem, dados), 0.2, 1.2)


static func fator_combate(personagem: Dictionary, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var modelo := _modelo_clima(personagem, dados)
	return clampf(_numero(modelo.get("combate", 1.0)), 0.5, 1.2)


static func visibilidade(personagem: Dictionary, dados: Dictionary = {}) -> float:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var modelo := _modelo_clima(personagem, dados)
	return clampf(_numero(modelo.get("visibilidade", 1.0)) * fator_noite(personagem, dados), 0.2, 1.2)


static func previsao_texto(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var partes: PackedStringArray = []
	for entrada in personagem["mundo"].get("previsao", []):
		if not entrada is Dictionary:
			continue
		var clima := str(entrada.get("clima", "limpo"))
		var nome := str(dados.get("climas", {}).get(clima, {}).get("nome", clima))
		partes.append("%dh: %s" % [roundi(_numero(entrada.get("em_horas", 0.0))), nome])
	return " | ".join(partes)


static func hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var mundo: Dictionary = personagem["mundo"]
	var clima := str(mundo.get("clima", "limpo"))
	var nome_clima := str(dados.get("climas", {}).get(clima, {}).get("nome", clima))
	return "Dia %d · %02dh · %s · %s · %s · Coleta %d%% · Combate %d%%" % [
		int(mundo.get("dia", 1)), int(floor(_numero(mundo.get("tempo", 0.0)))),
		str(mundo.get("estacao", "")).capitalize(), periodo(personagem, dados).capitalize(),
		nome_clima, roundi(fator_coleta(personagem, dados) * 100.0),
		roundi(fator_combate(personagem, dados) * 100.0),
	]
