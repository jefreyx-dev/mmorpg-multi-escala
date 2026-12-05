# Missões da cidade (Marco 16).
# Regras puras, sem UI: aceitar, acompanhar o progresso, entregar e pagar
# as recompensas. O painel e os NPCs vivem no main.gd / npc.gd.
#
# Tipos de missão:
#   coletar / entregar: contam os itens na mochila e são consumidos na entrega;
#   derrotar: contam abates registrados pelo combate desde o aceite.
extends RefCounted

const Mercado = preload("res://scripts/market_system.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const Gloria = preload("res://scripts/glory_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")

const ARQUIVO := "res://data/missoes.json"


static func carregar_dados() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO):
		return {"missoes": []}
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {"missoes": []}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	if not dados is Dictionary:
		return {"missoes": []}
	return dados


static func obter(dados: Dictionary, missao_id: String) -> Dictionary:
	var lista: Array = dados.get("missoes", [])
	for entrada in lista:
		if entrada is Dictionary and str(entrada.get("id", "")) == missao_id:
			return entrada
	return {}


static func missoes_do_npc(dados: Dictionary, npc_id: String) -> Array:
	var lista: Array = dados.get("missoes", [])
	var resultado: Array = []
	for entrada in lista:
		if entrada is Dictionary and str(entrada.get("npc_id", "")) == npc_id:
			resultado.append(entrada)
	return resultado


static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	if not personagem.get("missoes") is Dictionary:
		personagem["missoes"] = {}
	var estado: Dictionary = personagem["missoes"]
	if not estado.get("ativas") is Dictionary:
		estado["ativas"] = {}
	if not estado.get("concluidas") is Dictionary:
		estado["concluidas"] = {}
	if not estado.get("abates") is Dictionary:
		estado["abates"] = {}
	personagem["missoes"] = estado


static func _ativas(personagem: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	return personagem["missoes"]["ativas"]


static func _concluidas(personagem: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	return personagem["missoes"]["concluidas"]


static func _abates(personagem: Dictionary) -> Dictionary:
	normalizar_personagem(personagem)
	return personagem["missoes"]["abates"]


static func _contar_item(personagem: Dictionary, item_id: String) -> int:
	var inventario: Dictionary = personagem.get("inventario", {})
	return maxi(0, int(inventario.get(item_id, 0)))


static func _alvo(missao: Dictionary) -> int:
	var objetivo: Dictionary = missao.get("objetivo", {})
	return maxi(1, int(objetivo.get("quantidade", 1)))


# Progresso atual da missão (itens na mochila ou abates desde o aceite).
static func progresso(personagem: Dictionary, missao: Dictionary) -> int:
	var objetivo: Dictionary = missao.get("objetivo", {})
	var tipo := str(missao.get("tipo", "coletar"))
	if tipo == "derrotar":
		var mob_id := str(objetivo.get("mob_id", ""))
		var ativas := _ativas(personagem)
		var registro: Dictionary = ativas.get(str(missao.get("id", "")), {})
		var inicio := int(registro.get("inicio_abates", 0))
		var total := int(_abates(personagem).get(mob_id, 0))
		return maxi(0, total - inicio)
	return _contar_item(personagem, str(objetivo.get("item_id", "")))


static func estado(personagem: Dictionary, dados: Dictionary, missao_id: String) -> String:
	var missao := obter(dados, missao_id)
	if missao.is_empty():
		return "indisponivel"
	var ativas := _ativas(personagem)
	if ativas.has(missao_id):
		return "pronta" if progresso(personagem, missao) >= _alvo(missao) else "ativa"
	var concluidas := _concluidas(personagem)
	if bool(concluidas.get(missao_id, false)) and not bool(missao.get("repetivel", false)):
		return "concluida"
	return "disponivel"


static func aceitar(personagem: Dictionary, dados: Dictionary, missao_id: String) -> Dictionary:
	var missao := obter(dados, missao_id)
	if missao.is_empty():
		return {"ok": false, "texto": "Missão desconhecida."}
	if estado(personagem, dados, missao_id) != "disponivel":
		return {"ok": false, "texto": "Esta missão não está disponível."}
	var ativas := _ativas(personagem)
	var registro: Dictionary = {}
	if str(missao.get("tipo", "coletar")) == "derrotar":
		var objetivo: Dictionary = missao.get("objetivo", {})
		var mob_id := str(objetivo.get("mob_id", ""))
		registro["inicio_abates"] = int(_abates(personagem).get(mob_id, 0))
	ativas[missao_id] = registro
	personagem["missoes"]["ativas"] = ativas
	return {"ok": true, "texto": "Missão aceita: %s." % str(missao.get("titulo", missao_id))}


# Entrega a missão pronta, consome os itens (quando for o caso) e paga.
static func entregar(personagem: Dictionary, dados: Dictionary, missao_id: String, catalogo: Dictionary) -> Dictionary:
	var missao := obter(dados, missao_id)
	if missao.is_empty():
		return {"ok": false, "texto": "Missão desconhecida."}
	if estado(personagem, dados, missao_id) != "pronta":
		return {"ok": false, "texto": "A missão ainda não está pronta."}
	var objetivo: Dictionary = missao.get("objetivo", {})
	var tipo := str(missao.get("tipo", "coletar"))
	var quantidade := _alvo(missao)
	if tipo != "derrotar":
		var item_id := str(objetivo.get("item_id", ""))
		if not Inventario.remover_item(personagem, item_id, quantidade):
			return {"ok": false, "texto": "Faltam itens para entregar."}
	var recompensa: Dictionary = missao.get("recompensa", {})
	var ouro := maxi(0, int(recompensa.get("ouro", 0)))
	var xp := maxi(0, int(recompensa.get("xp", 0)))
	var gloria := maxi(0, int(recompensa.get("gloria", 0)))
	if ouro > 0:
		Mercado.adicionar_ouro(personagem, ouro)
	if xp > 0:
		Progressao.conceder_xp(personagem, xp)
	if gloria > 0:
		Gloria.adicionar(personagem, gloria)
	var itens: Array = recompensa.get("itens", [])
	for entrada in itens:
		if entrada is Dictionary:
			var item_id := str(entrada.get("id", ""))
			var qtd := maxi(1, int(entrada.get("quantidade", 1)))
			Inventario.adicionar_item(personagem, item_id, qtd, catalogo)
	var ativas := _ativas(personagem)
	ativas.erase(missao_id)
	personagem["missoes"]["ativas"] = ativas
	var concluidas := _concluidas(personagem)
	concluidas[missao_id] = true
	personagem["missoes"]["concluidas"] = concluidas
	return {
		"ok": true,
		"texto": "Missão concluída: %s. +%d ouro, +%d XP, +%d Glória." % [
			str(missao.get("titulo", missao_id)), ouro, xp, gloria
		]
	}


# O combate chama isto ao vencer um mob do mundo.
static func registrar_abate(personagem: Dictionary, mob_id: String) -> void:
	if personagem.is_empty() or mob_id.is_empty():
		return
	var abates := _abates(personagem)
	abates[mob_id] = int(abates.get(mob_id, 0)) + 1
	personagem["missoes"]["abates"] = abates


static func texto_objetivo(personagem: Dictionary, missao: Dictionary, catalogo: Dictionary) -> String:
	var objetivo: Dictionary = missao.get("objetivo", {})
	var tipo := str(missao.get("tipo", "coletar"))
	var alvo := _alvo(missao)
	var atual := mini(progresso(personagem, missao), alvo)
	if tipo == "derrotar":
		var nome := str(objetivo.get("nome", objetivo.get("mob_id", "monstros")))
		return "%d/%d %s" % [atual, alvo, nome]
	var item_id := str(objetivo.get("item_id", ""))
	var item := Inventario.buscar_item(catalogo, item_id)
	var nome_item := str(item.get("nome", item_id))
	return "%d/%d %s" % [atual, alvo, nome_item]


# Linha do HUD: primeira missão ativa, com aviso quando já pode entregar.
static func texto_hud(personagem: Dictionary, dados: Dictionary, catalogo: Dictionary) -> String:
	var ativas := _ativas(personagem)
	var chaves: Array = ativas.keys()
	for chave in chaves:
		var missao_id := str(chave)
		var missao := obter(dados, missao_id)
		if missao.is_empty():
			continue
		var texto := "Missão: %s — %s" % [
			str(missao.get("titulo", "")), texto_objetivo(personagem, missao, catalogo)
		]
		if estado(personagem, dados, missao_id) == "pronta":
			texto = "Pronta para entregar — " + texto
		return texto
	return "Missão: fale com os NPCs da cidade (E)"
