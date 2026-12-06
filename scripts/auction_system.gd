# Marco 75: leilão, ordens e caravanas.
# Economia local determinística entre o jogador e contrapartes simuladas.
# O modo online real fica no adaptador do Marco 77; aqui nenhuma operação
# depende de servidor e tudo persiste no save.
extends RefCounted

const ARQUIVO := "res://data/leilao.json"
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
	var estado: Dictionary = personagem.get("leilao", {}) if personagem.get("leilao") is Dictionary else {}
	estado["ordens"] = estado.get("ordens", []) if estado.get("ordens") is Array else []
	estado["historico"] = estado.get("historico", []) if estado.get("historico") is Array else []
	estado["caravanas"] = estado.get("caravanas", []) if estado.get("caravanas") is Array else []
	estado["precos"] = estado.get("precos", {}) if estado.get("precos") is Dictionary else {}
	estado["reputacao"] = _numero(estado.get("reputacao", 0.0))
	personagem["leilao"] = estado


static func _taxa(valor: float, dados: Dictionary) -> int:
	var taxas: Dictionary = dados.get("taxas", {})
	return maxi(int(taxas.get("minima", 1)), roundi(valor * _numero(taxas.get("ordem", 0.05))))


static func _inventario(personagem: Dictionary) -> Dictionary:
	return personagem.get("inventario", {}) if personagem.get("inventario") is Dictionary else {}


static func _adicionar_item(personagem: Dictionary, item_id: String, quantidade: int) -> void:
	var inventario := _inventario(personagem)
	inventario[item_id] = maxi(0, int(inventario.get(item_id, 0)) + quantidade)
	if int(inventario[item_id]) <= 0:
		inventario.erase(item_id)
	personagem["inventario"] = inventario


static func criar_ordem(personagem: Dictionary, tipo: String, item_id: String, quantidade: int,
		preco: int, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if tipo not in ["venda", "compra"]:
		return {"ok": false, "texto": "Tipo de ordem inválido."}
	var qtd := maxi(1, quantidade)
	var valor := maxi(1, preco) * qtd
	var estado: Dictionary = personagem["leilao"]
	if estado["ordens"].size() >= int(dados.get("limites", {}).get("ordens_max", 12)):
		return {"ok": false, "texto": "O livro de ordens está cheio."}
	var taxa := _taxa(valor, dados)
	if tipo == "venda":
		var inventario := _inventario(personagem)
		if int(inventario.get(item_id, 0)) < qtd:
			return {"ok": false, "texto": "Você não tem essa quantidade para vender."}
		if not Mercado.gastar_ouro(personagem, taxa):
			return {"ok": false, "texto": "Ouro insuficiente para a taxa da ordem."}
		inventario[item_id] = int(inventario[item_id]) - qtd
		if int(inventario[item_id]) <= 0:
			inventario.erase(item_id)
		personagem["inventario"] = inventario
	else:
		if not Mercado.gastar_ouro(personagem, valor + taxa):
			return {"ok": false, "texto": "Ouro insuficiente para a ordem de compra e a taxa."}
	var ordens: Array = estado["ordens"]
	var ordem := {
		"id": "ordem_%d" % (ordens.size() + 1 + int(estado["historico"].size())),
		"tipo": tipo, "item": item_id, "quantidade": qtd, "preco": maxi(1, preco),
		"taxa": taxa, "valor": valor, "estado": "aberta",
		"criada_em": Time.get_unix_time_from_system(),
	}
	ordens.append(ordem)
	estado["ordens"] = ordens
	personagem["leilao"] = estado
	return {"ok": true, "ordem": ordem, "taxa": taxa, "texto": "Ordem de %s criada (taxa %d)." % [tipo, taxa]}


static func _registrar_preco(personagem: Dictionary, item_id: String, preco: int, tipo: String,
		dados: Dictionary) -> void:
	var estado: Dictionary = personagem["leilao"]
	var precos: Dictionary = estado["precos"]
	var lista: Array = precos.get(item_id, []) if precos.get(item_id) is Array else []
	lista.push_front({"preco": preco, "tipo": tipo, "em": Time.get_unix_time_from_system()})
	while lista.size() > int(dados.get("limites", {}).get("historico_max", 60)):
		lista.pop_back()
	precos[item_id] = lista
	estado["precos"] = precos
	personagem["leilao"] = estado


static func executar_ordem(personagem: Dictionary, ordem_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["leilao"]
	var ordens: Array = estado["ordens"]
	for i in ordens.size():
		var ordem: Dictionary = ordens[i]
		if str(ordem.get("id", "")) != ordem_id or str(ordem.get("estado", "")) != "aberta":
			continue
		var item_id := str(ordem.get("item", ""))
		var qtd := int(ordem.get("quantidade", 1))
		var preco := int(ordem.get("preco", 1))
		var valor := int(ordem.get("valor", preco * qtd))
		if str(ordem.get("tipo", "")) == "venda":
			Mercado.adicionar_ouro(personagem, valor)
		else:
			_adicionar_item(personagem, item_id, qtd)
		ordem["estado"] = "executada"
		ordens.remove_at(i)
		estado["ordens"] = ordens
		estado["reputacao"] = _numero(estado.get("reputacao", 0.0)) + 0.5
		var historico: Array = estado["historico"]
		historico.push_front({
			"id": ordem_id, "tipo": ordem.get("tipo", ""), "item": item_id,
			"quantidade": qtd, "preco": preco, "estado": "executada",
			"em": Time.get_unix_time_from_system(),
		})
		while historico.size() > int(dados.get("limites", {}).get("historico_max", 60)):
			historico.pop_back()
		estado["historico"] = historico
		personagem["leilao"] = estado
		_registrar_preco(personagem, item_id, preco, str(ordem.get("tipo", "")), dados)
		return {
			"ok": true, "tipo": ordem.get("tipo", ""), "item": item_id,
			"texto": "Ordem executada: %s x%d por %d." % [item_id, qtd, valor],
		}
	return {"ok": false, "texto": "Ordem não encontrada ou já executada."}


static func cancelar_ordem(personagem: Dictionary, ordem_id: String, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["leilao"]
	var ordens: Array = estado["ordens"]
	for i in ordens.size():
		var ordem: Dictionary = ordens[i]
		if str(ordem.get("id", "")) != ordem_id:
			continue
		if str(ordem.get("tipo", "")) == "venda":
			_adicionar_item(personagem, str(ordem.get("item", "")), int(ordem.get("quantidade", 1)))
		else:
			Mercado.adicionar_ouro(personagem, int(ordem.get("valor", 0)))
		ordens.remove_at(i)
		estado["ordens"] = ordens
		personagem["leilao"] = estado
		return {"ok": true, "texto": "Ordem cancelada; o item ou ouro foi devolvido (taxa não reembolsada)."}
	return {"ok": false, "texto": "Ordem não encontrada."}


static func enviar_caravana(personagem: Dictionary, origem: String, destino: String, item_id: String,
		quantidade: int, agora: float = 0.0, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if agora <= 0.0:
		agora = Time.get_unix_time_from_system()
	var qtd := maxi(1, quantidade)
	var inventario := _inventario(personagem)
	if int(inventario.get(item_id, 0)) < qtd:
		return {"ok": false, "texto": "Itens insuficientes para a caravana."}
	var estado: Dictionary = personagem["leilao"]
	if estado["caravanas"].size() >= int(dados.get("limites", {}).get("caravanas_max", 6)):
		return {"ok": false, "texto": "Há caravanas demais na estrada."}
	var regras: Dictionary = dados.get("caravana", {})
	var taxa := maxi(1, roundi(_numero(regras.get("horas_viagem", 2.0)) * 4.0))
	if not Mercado.gastar_ouro(personagem, taxa):
		return {"ok": false, "texto": "Ouro insuficiente para contratar a caravana."}
	inventario[item_id] = int(inventario[item_id]) - qtd
	if int(inventario[item_id]) <= 0:
		inventario.erase(item_id)
	personagem["inventario"] = inventario
	var caravanas: Array = estado["caravanas"]
	var caravana := {
		"id": "caravana_%d" % (caravanas.size() + 1 + int(estado["historico"].size())),
		"origem": origem, "destino": destino, "item": item_id, "quantidade": qtd,
		"partida_em": agora, "chega_em": agora + _numero(regras.get("horas_viagem", 2.0)) * 3600.0,
		"risco": _numero(regras.get("risco_base", 0.15)), "estado": "viajando",
	}
	caravanas.append(caravana)
	estado["caravanas"] = caravanas
	personagem["leilao"] = estado
	return {"ok": true, "caravana": caravana, "texto": "Caravana parte de %s para %s." % [origem, destino]}


static func avancar_caravana(personagem: Dictionary, caravana_id: String, agora: float = 0.0,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if agora <= 0.0:
		agora = Time.get_unix_time_from_system()
	var estado: Dictionary = personagem["leilao"]
	var caravanas: Array = estado["caravanas"]
	for i in caravanas.size():
		var caravana: Dictionary = caravanas[i]
		if str(caravana.get("id", "")) != caravana_id:
			continue
		if _numero(caravana.get("chega_em", 0.0)) > agora:
			return {"ok": false, "texto": "A caravana ainda está na estrada."}
		var regras: Dictionary = dados.get("caravana", {})
		var semente := absi(hash(caravana_id + ":" + str(int(agora))))
		var perdeu := float(semente % 100) / 100.0 < _numero(caravana.get("risco", 0.15))
		caravanas.remove_at(i)
		estado["caravanas"] = caravanas
		var historico: Array = estado["historico"]
		if perdeu:
			historico.push_front({
				"id": caravana_id, "tipo": "caravana", "item": caravana.get("item", ""),
				"quantidade": 0, "estado": "saqueada", "em": agora,
			})
			estado["reputacao"] = _numero(estado.get("reputacao", 0.0)) - 1.0
			personagem["leilao"] = estado
			return {"ok": true, "perdeu": true, "texto": "A caravana foi saqueada; a carga se perdeu."}
		var recompensa := int(regras.get("recompensa_ouro", 25)) * int(caravana.get("quantidade", 1))
		Mercado.adicionar_ouro(personagem, recompensa)
		historico.push_front({
			"id": caravana_id, "tipo": "caravana", "item": caravana.get("item", ""),
			"quantidade": int(caravana.get("quantidade", 1)), "estado": "entregue", "em": agora,
		})
		while historico.size() > int(dados.get("limites", {}).get("historico_max", 60)):
			historico.pop_back()
		estado["historico"] = historico
		estado["reputacao"] = _numero(estado.get("reputacao", 0.0)) + 1.0
		personagem["leilao"] = estado
		return {"ok": true, "perdeu": false, "ouro": recompensa, "texto": "Caravana entregue: +%d de ouro." % recompensa}
	return {"ok": false, "texto": "Caravana não encontrada."}


static func historico_precos(personagem: Dictionary, item_id: String) -> Array:
	normalizar_personagem(personagem)
	var estado: Dictionary = personagem["leilao"]
	var precos: Dictionary = estado.get("precos", {})
	return precos.get(item_id, []) if precos.get(item_id) is Array else []


static func texto_painel(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["leilao"]
	var linhas: PackedStringArray = []
	linhas.append("Leilão: %d ordem(s) aberta(s) | Reputação: %d | Caravanas: %d" % [
		estado["ordens"].size(), roundi(_numero(estado.get("reputacao", 0.0))),
		estado["caravanas"].size(),
	])
	for ordem in estado["ordens"]:
		if ordem is Dictionary:
			linhas.append("• %s %s x%d a %d (%s)" % [
				str(ordem.get("tipo", "")).capitalize(), str(ordem.get("item", "")),
				int(ordem.get("quantidade", 1)), int(ordem.get("preco", 1)), str(ordem.get("id", "")),
			])
	if not estado["historico"].is_empty():
		var ultimo: Dictionary = estado["historico"][0]
		linhas.append("Última operação: %s (%s)" % [str(ultimo.get("id", "")), str(ultimo.get("estado", ""))])
	return "\n".join(linhas)
