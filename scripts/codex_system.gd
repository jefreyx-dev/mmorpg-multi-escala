# Marco 37: codex, bestiário e enciclopédia.
#
# Cada entrada tem categoria (item, mob, deus, planeta, receita), região e
# era. O save guarda só a lista de chaves desbloqueadas; os textos e filtros
# vêm de data/codex.json. Assim corrigir um texto não reescreve o save.
extends RefCounted

const ARQUIVO := "res://data/codex.json"
const CATEGORIAS := ["item", "mob", "deus", "planeta", "receita"]
const ROTULOS := {
	"item": "Itens", "mob": "Bestiário", "deus": "Deuses",
	"planeta": "Planetas", "receita": "Receitas",
}


static func carregar_dados() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO):
		return {"entradas": []}
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {"entradas": []}
	var bruto = JSON.parse_string(arquivo.get_as_text())
	if not bruto is Dictionary:
		return {"entradas": []}
	var dados: Dictionary = bruto
	if not dados.get("entradas") is Array:
		dados["entradas"] = []
	return dados


static func normalizar_personagem(personagem: Dictionary, _dados: Dictionary = {}) -> void:
	if not personagem.get("codex") is Dictionary:
		personagem["codex"] = {}
	var codex: Dictionary = personagem["codex"]
	if not codex.get("desbloqueados") is Array:
		codex["desbloqueados"] = []
	if not codex.get("visitas") is Array:
		codex["visitas"] = []
	personagem["codex"] = codex


static func chave(categoria: String, alvo: String) -> String:
	return categoria + ":" + alvo


static func _entrada(dados: Dictionary, categoria: String, alvo: String) -> Dictionary:
	for entrada in dados.get("entradas", []):
		if entrada is Dictionary and str(entrada.get("categoria", "")) == categoria \
				and str(entrada.get("id", "")) == alvo:
			return entrada
	return {}


static func registrar(personagem: Dictionary, categoria: String, alvo: String,
		dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	if not CATEGORIAS.has(categoria):
		return {"ok": false, "novo": false, "texto": "Categoria desconhecida."}
	var entrada := _entrada(dados, categoria, alvo)
	if entrada.is_empty():
		return {"ok": false, "novo": false, "texto": "Entrada não catalogada."}
	var codex: Dictionary = personagem["codex"]
	var desbloqueados: Array = codex.get("desbloqueados", [])
	var marca := chave(categoria, alvo)
	var novo := not desbloqueados.has(marca)
	if novo:
		desbloqueados.append(marca)
		desbloqueados.sort()
		codex["desbloqueados"] = desbloqueados
		if categoria == "planeta" and not (codex["visitas"] as Array).has(alvo):
			(codex["visitas"] as Array).append(alvo)
		personagem["codex"] = codex
	return {
		"ok": true, "novo": novo,
		"texto": ("Descoberto: " if novo else "Já catalogado: ") + str(entrada.get("nome", alvo)),
		"entrada": entrada,
	}


static func registrar_item(personagem: Dictionary, item_id: String, dados: Dictionary = {}) -> Dictionary:
	return registrar(personagem, "item", item_id, dados)


static func registrar_mob(personagem: Dictionary, mob_id: String, dados: Dictionary = {}) -> Dictionary:
	return registrar(personagem, "mob", mob_id, dados)


static func registrar_deus(personagem: Dictionary, deus_id: String, dados: Dictionary = {}) -> Dictionary:
	return registrar(personagem, "deus", deus_id, dados)


static func registrar_planeta(personagem: Dictionary, planeta_id: String, dados: Dictionary = {}) -> Dictionary:
	return registrar(personagem, "planeta", planeta_id, dados)


# Percorre mochila e equipamento e cataloga tudo que o jogador já possui.
# Chamado ao abrir o codex e depois de coletas/equipar.
static func sincronizar_inventario(personagem: Dictionary, catalogo: Dictionary,
		dados: Dictionary = {}) -> int:
	if dados.is_empty():
		dados = carregar_dados()
	var ids: Array = []
	var inventario: Dictionary = personagem.get("inventario", {}) if personagem.get("inventario") is Dictionary else {}
	for item_id in inventario:
		if int(inventario[item_id]) > 0:
			ids.append(str(item_id))
	var equipamento: Dictionary = personagem.get("equipamento", {}) if personagem.get("equipamento") is Dictionary else {}
	for slot in equipamento:
		if not str(equipamento[slot]).is_empty():
			ids.append(str(equipamento[slot]))
	var novos := 0
	for item_id in ids:
		if _entrada(dados, "item", item_id).is_empty():
			continue
		var resultado := registrar(personagem, "item", item_id, dados)
		if bool(resultado.get("novo", false)):
			novos += 1
	return novos


static func desbloqueado(personagem: Dictionary, categoria: String, alvo: String) -> bool:
	normalizar_personagem(personagem)
	var lista: Array = (personagem.get("codex", {}) as Dictionary).get("desbloqueados", [])
	return lista.has(chave(categoria, alvo))


static func entradas(personagem: Dictionary, dados: Dictionary = {}, categoria: String = "",
		busca: String = "", regiao: String = "", era: String = "") -> Array:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var termo := busca.strip_edges().to_lower()
	var resultado: Array = []
	for entrada in dados.get("entradas", []):
		if not entrada is Dictionary:
			continue
		if not categoria.is_empty() and categoria != "todos" and str(entrada.get("categoria", "")) != categoria:
			continue
		if not regiao.is_empty() and str(entrada.get("regiao", "")) != regiao:
			continue
		if not era.is_empty() and str(entrada.get("era", "")) != era:
			continue
		if not termo.is_empty():
			var texto := (str(entrada.get("nome", "")) + " " + str(entrada.get("texto", "")) + " " + str(entrada.get("regiao", ""))).to_lower()
			if not texto.contains(termo):
				continue
		var linha: Dictionary = entrada.duplicate(true)
		linha["desbloqueado"] = desbloqueado(personagem, str(entrada.get("categoria", "")), str(entrada.get("id", "")))
		resultado.append(linha)
	return resultado


static func progresso(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	if dados.is_empty():
		dados = carregar_dados()
	normalizar_personagem(personagem, dados)
	var total := (dados.get("entradas", []) as Array).size()
	var feitos := 0
	for entrada in dados.get("entradas", []):
		if entrada is Dictionary and desbloqueado(personagem, str(entrada.get("categoria", "")), str(entrada.get("id", ""))):
			feitos += 1
	return {
		"desbloqueados": feitos, "total": total,
		"percentual": 100.0 * float(feitos) / float(maxi(1, total)),
	}


static func texto_painel(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if dados.is_empty():
		dados = carregar_dados()
	var p := progresso(personagem, dados)
	var por_categoria: PackedStringArray = []
	for categoria in CATEGORIAS:
		var total := 0
		var feitos := 0
		for entrada in dados.get("entradas", []):
			if entrada is Dictionary and str(entrada.get("categoria", "")) == categoria:
				total += 1
				if desbloqueado(personagem, categoria, str(entrada.get("id", ""))):
					feitos += 1
		if total > 0:
			por_categoria.append("%s %d/%d" % [str(ROTULOS.get(categoria, categoria)), feitos, total])
	return "Codex: %d/%d (%.0f%%) — %s" % [
		int(p.get("desbloqueados", 0)), int(p.get("total", 0)), float(p.get("percentual", 0.0)),
		", ".join(por_categoria),
	]


static func regioes(dados: Dictionary) -> Array:
	var lista: Array = []
	for entrada in dados.get("entradas", []):
		if entrada is Dictionary and not lista.has(str(entrada.get("regiao", ""))):
			lista.append(str(entrada.get("regiao", "")))
	lista.sort()
	return lista


static func eras(dados: Dictionary) -> Array:
	var lista: Array = []
	for entrada in dados.get("entradas", []):
		if entrada is Dictionary and not lista.has(str(entrada.get("era", ""))):
			lista.append(str(entrada.get("era", "")))
	lista.sort()
	return lista
