# Dados dos NPCs da cidade (Marco 16).
# Só leitura: o main.gd cria os NPCs e o quest_system.gd cuida das missões.
extends RefCounted

const ARQUIVO := "res://data/npcs.json"


static func carregar_dados() -> Dictionary:
	if not FileAccess.file_exists(ARQUIVO):
		return {"npcs": []}
	var arquivo := FileAccess.open(ARQUIVO, FileAccess.READ)
	if arquivo == null:
		return {"npcs": []}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	arquivo.close()
	if not dados is Dictionary:
		return {"npcs": []}
	return dados


static func obter(dados: Dictionary, npc_id: String) -> Dictionary:
	var lista: Array = dados.get("npcs", [])
	for entrada in lista:
		if entrada is Dictionary and str(entrada.get("id", "")) == npc_id:
			return entrada
	return {}


static func da_cidade(dados: Dictionary, cidade_id: String) -> Array:
	var lista: Array = dados.get("npcs", [])
	var resultado: Array = []
	for entrada in lista:
		if entrada is Dictionary and str(entrada.get("cidade_id", "")) == cidade_id:
			resultado.append(entrada)
	return resultado


static func cor(npc: Dictionary) -> Color:
	var texto := str(npc.get("cor", "b8a88a"))
	if Color.html_is_valid(texto):
		return Color(texto)
	return Color("b8a88a")
