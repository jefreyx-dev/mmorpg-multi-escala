# Marco 73: NPCs com rotina e economia viva.
# Cada NPC segue casa/trabalho/lazer/sono conforme a hora do mundo. As lojas
# reabastecem com o tempo, o preço reage ao estoque e a memória de eventos
# gera fofocas persistentes no save.
extends RefCounted

const ARQUIVO := "res://data/mundo_vivo.json"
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
	var estado: Dictionary = personagem.get("mundo_vivo", {}) if personagem.get("mundo_vivo") is Dictionary else {}
	var npcs: Dictionary = estado.get("npcs", {}) if estado.get("npcs") is Dictionary else {}
	for npc_id in dados.get("rotinas", {}):
		var atual: Dictionary = npcs.get(npc_id, {}) if npcs.get(npc_id) is Dictionary else {}
		atual["atividade"] = str(atual.get("atividade", "sono"))
		atual["local"] = str(atual.get("local", "casa"))
		atual["ultima_hora"] = _numero(atual.get("ultima_hora", -1.0))
		npcs[npc_id] = atual
	estado["npcs"] = npcs
	var lojas: Dictionary = estado.get("lojas", {}) if estado.get("lojas") is Dictionary else {}
	for loja_id in dados.get("lojas", {}):
		var modelo: Dictionary = dados["lojas"][loja_id] if dados["lojas"][loja_id] is Dictionary else {}
		var loja: Dictionary = lojas.get(loja_id, {}) if lojas.get(loja_id) is Dictionary else {}
		var estoque: Dictionary = loja.get("estoque", {}) if loja.get("estoque") is Dictionary else {}
		for item_id in modelo.get("estoque", {}):
			if not estoque.has(item_id):
				estoque[item_id] = int(modelo["estoque"][item_id])
		loja["estoque"] = estoque
		var precos: Dictionary = loja.get("preco", {}) if loja.get("preco") is Dictionary else {}
		for item_id in modelo.get("preco_base", {}):
			if not precos.has(item_id):
				precos[item_id] = int(modelo["preco_base"][item_id])
		loja["preco"] = precos
		loja["ultima_atualizacao"] = _numero(loja.get("ultima_atualizacao", 0.0))
		lojas[loja_id] = loja
	estado["lojas"] = lojas
	estado["memoria"] = estado.get("memoria", []) if estado.get("memoria") is Array else []
	estado["fofocas"] = estado.get("fofocas", []) if estado.get("fofocas") is Array else []
	estado["ultima_hora"] = _numero(estado.get("ultima_hora", -1.0))
	personagem["mundo_vivo"] = estado


static func atividade_para(rotina: Array, hora: float) -> Dictionary:
	var h := fposmod(hora, 24.0)
	for entrada in rotina:
		if not entrada is Dictionary:
			continue
		var inicio := _numero(entrada.get("inicio", 0.0))
		var fim := _numero(entrada.get("fim", 24.0))
		var dentro := (inicio <= h and h < fim) if inicio <= fim else (h >= inicio or h < fim)
		if dentro:
			return entrada
	return {"atividade": "sono", "local": "casa"}


static func atividade_npc(personagem: Dictionary, npc_id: String, hora: float,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var rotina: Array = dados.get("rotinas", {}).get(npc_id, []) if dados.get("rotinas", {}).get(npc_id) is Array else []
	return atividade_para(rotina, hora)


static func atualizar(personagem: Dictionary, hora: float, agora: float = 0.0,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["mundo_vivo"]
	var npcs: Dictionary = estado["npcs"]
	var mudancas: Array = []
	for npc_id in dados.get("rotinas", {}):
		var antes: Dictionary = npcs.get(npc_id, {})
		var atividade := atividade_npc(personagem, npc_id, hora, dados)
		if str(antes.get("atividade", "")) != str(atividade.get("atividade", "")) \
			or str(antes.get("local", "")) != str(atividade.get("local", "")):
			mudancas.append("%s foi para %s (%s)." % [
				npc_id, str(atividade.get("local", "casa")), str(atividade.get("atividade", ""))
			])
		var atual: Dictionary = npcs.get(npc_id, {})
		atual["atividade"] = str(atividade.get("atividade", "sono"))
		atual["local"] = str(atividade.get("local", "casa"))
		atual["ultima_hora"] = hora
		npcs[npc_id] = atual
	estado["npcs"] = npcs
	estado["ultima_hora"] = hora
	var horas := 0.0
	if agora > 0.0 and _numero(estado.get("ultima_atualizacao", 0.0)) > 0.0:
		horas = clampf((agora - _numero(estado.get("ultima_atualizacao", 0.0))) / 3600.0, 0.0, 24.0)
	estado["ultima_atualizacao"] = agora
	var lojas: Dictionary = estado["lojas"]
	var reabastecidas: Array = []
	for loja_id in lojas:
		var modelo: Dictionary = dados.get("lojas", {}).get(loja_id, {}) if dados.get("lojas", {}).get(loja_id) is Dictionary else {}
		var loja: Dictionary = lojas[loja_id]
		var estoque: Dictionary = loja.get("estoque", {})
		var maximo := int(modelo.get("estoque_max", 60))
		var taxa := _numero(modelo.get("reabastece_por_hora", 1.0))
		for item_id in estoque:
			var ganho := int(floor(taxa * maxf(horas, 0.25)))
			if ganho > 0:
				estoque[item_id] = mini(maximo, int(estoque[item_id]) + ganho)
		loja["estoque"] = estoque
		loja["preco"] = _recalcular_precos(loja, modelo)
		lojas[loja_id] = loja
		if horas > 0.0:
			reabastecidas.append(loja_id)
	estado["lojas"] = lojas
	personagem["mundo_vivo"] = estado
	return {
		"ok": true, "mudancas": mudancas, "reabastecidas": reabastecidas,
		"hora": hora, "texto": "Rotinas atualizadas; %d loja(s) reabastecida(s)." % reabastecidas.size(),
	}


static func _recalcular_precos(loja: Dictionary, modelo: Dictionary) -> Dictionary:
	var estoque: Dictionary = loja.get("estoque", {})
	var base: Dictionary = modelo.get("preco_base", {})
	var maximo := maxi(1, int(modelo.get("estoque_max", 60)))
	var precos: Dictionary = {}
	for item_id in base:
		var quantidade := maxi(0, int(estoque.get(item_id, 0)))
		var escassez := 1.0 - clampf(float(quantidade) / float(maximo), 0.0, 1.0)
		precos[item_id] = maxi(1, roundi(_numero(base[item_id]) * (1.0 + escassez * 1.5)))
	return precos


static func preco(personagem: Dictionary, loja_id: String, item_id: String, dados: Dictionary = {}) -> int:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var loja: Dictionary = personagem["mundo_vivo"]["lojas"].get(loja_id, {})
	var precos: Dictionary = loja.get("preco", {})
	return int(precos.get(item_id, 0))


static func comprar(personagem: Dictionary, loja_id: String, item_id: String, quantidade: int = 1,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var qtd := maxi(1, quantidade)
	var estado: Dictionary = personagem["mundo_vivo"]
	var loja: Dictionary = estado["lojas"].get(loja_id, {}) if estado["lojas"].get(loja_id) is Dictionary else {}
	if loja.is_empty():
		return {"ok": false, "texto": "Loja desconhecida."}
	var estoque: Dictionary = loja.get("estoque", {})
	if int(estoque.get(item_id, 0)) < qtd:
		return {"ok": false, "texto": "Estoque insuficiente."}
	var custo := preco(personagem, loja_id, item_id, dados) * qtd
	if not Mercado.gastar_ouro(personagem, custo):
		return {"ok": false, "texto": "Ouro insuficiente."}
	estoque[item_id] = int(estoque[item_id]) - qtd
	loja["estoque"] = estoque
	var modelo: Dictionary = dados.get("lojas", {}).get(loja_id, {}) if dados.get("lojas", {}).get(loja_id) is Dictionary else {}
	loja["preco"] = _recalcular_precos(loja, modelo)
	estado["lojas"][loja_id] = loja
	personagem["mundo_vivo"] = estado
	var inventario: Dictionary = personagem.get("inventario", {}) if personagem.get("inventario") is Dictionary else {}
	inventario[item_id] = int(inventario.get(item_id, 0)) + qtd
	personagem["inventario"] = inventario
	registrar_memoria(personagem, "Comprou %d %s em %s." % [qtd, item_id, loja_id], dados)
	return {"ok": true, "custo": custo, "texto": "Comprou %d %s por %d de ouro." % [qtd, item_id, custo]}


static func registrar_memoria(personagem: Dictionary, texto: String, dados: Dictionary = {}) -> void:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["mundo_vivo"]
	var memoria: Array = estado.get("memoria", [])
	memoria.push_front({"texto": texto, "em": Time.get_unix_time_from_system()})
	while memoria.size() > 40:
		memoria.pop_back()
	estado["memoria"] = memoria
	personagem["mundo_vivo"] = estado


static func fofoca(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["mundo_vivo"]
	var lista: Array = dados.get("fofocas", [])
	if not estado.get("memoria", []).is_empty():
		lista = estado["memoria"]
	var semente := absi(hash(str(estado.get("ultima_hora", 0.0)) + str(lista.size())))
	if lista.is_empty():
		return "O vale segue em silêncio."
	var entrada: Variant = lista[semente % lista.size()]
	if entrada is Dictionary:
		return str(entrada.get("texto", ""))
	return str(entrada)


static func texto_painel(personagem: Dictionary, hora: float, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var estado: Dictionary = personagem["mundo_vivo"]
	var linhas: PackedStringArray = []
	for npc_id in estado.get("npcs", {}):
		var npc: Dictionary = estado["npcs"][npc_id]
		linhas.append("%s: %s em %s" % [
			str(npc_id).capitalize(), str(npc.get("atividade", "")).capitalize(),
			str(npc.get("local", ""))
		])
	for loja_id in estado.get("lojas", {}):
		var loja: Dictionary = estado["lojas"][loja_id]
		var total := 0
		for item_id in loja.get("estoque", {}):
			total += int(loja["estoque"][item_id])
		linhas.append("%s: %d itens em estoque" % [str(loja_id).capitalize(), total])
	linhas.append("Fofoca: %s" % fofoca(personagem, dados))
	return "\n".join(linhas)
