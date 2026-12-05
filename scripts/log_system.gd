# Sala de Log (Marco 20).
# Registro público e persistente das ações do personagem. As entradas vivem
# no save (personagem["log"]) e são exibidas no diorama da Sala de Log.
# Sem cena e sem UI: o painel e o diorama vivem em main.gd e log_room.gd.
extends RefCounted

const ARQUIVO_DADOS := "res://data/log.json"
const CATEGORIA_PADRAO := "geral"

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/log.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados da Sala de Log contêm JSON inválido.")
	return _cache


static func categorias(dados: Dictionary) -> Array:
	var lista: Array = dados.get("categorias", [])
	return lista


static func categoria(dados: Dictionary, categoria_id: String) -> Dictionary:
	for entrada in categorias(dados):
		if entrada is Dictionary and str(entrada.get("id", "")) == categoria_id:
			return entrada
	return {}


static func nome_categoria(dados: Dictionary, categoria_id: String) -> String:
	var info := categoria(dados, categoria_id)
	if info.is_empty():
		return "Geral"
	return str(info.get("nome", "Geral"))


static func cor_categoria(dados: Dictionary, categoria_id: String) -> Color:
	var info := categoria(dados, categoria_id)
	if info.is_empty():
		return Color("d9d9d9")
	return Color(str(info.get("cor", "d9d9d9")))


static func limite(dados: Dictionary) -> int:
	return maxi(1, int(dados.get("limite", 200)))


# Garante o log em qualquer save, inclusive nos anteriores ao Marco 20.
# Entradas inválidas são descartadas e o excesso antigo é cortado.
static func normalizar_personagem(personagem: Dictionary, dados: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados_log := dados if not dados.is_empty() else carregar_dados()
	var bruto: Variant = personagem.get("log", [])
	var lista: Array = bruto if bruto is Array else []
	var limpos: Array = []
	for entrada in lista:
		if not entrada is Dictionary:
			continue
		var e: Dictionary = entrada
		var texto := str(e.get("texto", "")).strip_edges()
		if texto.is_empty():
			continue
		var categoria_id := str(e.get("categoria", CATEGORIA_PADRAO))
		var em := int(e.get("em", 0))
		var quando := str(e.get("quando", "")).strip_edges()
		if quando.is_empty():
			quando = _formatar_unix(em)
		limpos.append({
			"em": em,
			"quando": quando,
			"categoria": categoria_id,
			"texto": texto,
		})
	var maximo := limite(dados_log)
	if limpos.size() > maximo:
		limpos = limpos.slice(limpos.size() - maximo, limpos.size())
	personagem["log"] = limpos


# Acrescenta uma entrada no fim do registro e corta as mais antigas.
static func registrar(personagem: Dictionary, categoria_id: String, texto: String,
		dados: Dictionary = {}) -> Dictionary:
	if personagem.is_empty():
		return {}
	var limpo := texto.strip_edges()
	if limpo.is_empty():
		return {}
	var dados_log := dados if not dados.is_empty() else carregar_dados()
	var agora := int(Time.get_unix_time_from_system())
	var entrada := {
		"em": agora,
		"quando": _formatar_agora(),
		"categoria": categoria_id,
		"texto": limpo,
	}
	var bruto: Variant = personagem.get("log", [])
	var lista: Array = bruto.duplicate(true) if bruto is Array else []
	lista.append(entrada)
	var maximo := limite(dados_log)
	if lista.size() > maximo:
		lista = lista.slice(lista.size() - maximo, lista.size())
	personagem["log"] = lista
	return entrada


static func registros(personagem: Dictionary) -> Array:
	var bruto: Variant = personagem.get("log", [])
	return bruto.duplicate(true) if bruto is Array else []


# Mais recentes primeiro, que é a ordem exibida no painel.
static func registros_recentes(personagem: Dictionary, quantidade: int = 0) -> Array:
	var lista := registros(personagem)
	var invertida: Array = []
	for i in range(lista.size() - 1, -1, -1):
		invertida.append(lista[i])
	if quantidade > 0:
		return invertida.slice(0, quantidade)
	return invertida


static func registros_por_categoria(personagem: Dictionary, categoria_id: String) -> Array:
	var filtrados: Array = []
	for entrada in registros(personagem):
		if entrada is Dictionary and str(entrada.get("categoria", "")) == categoria_id:
			filtrados.append(entrada)
	return filtrados


static func total(personagem: Dictionary) -> int:
	return registros(personagem).size()


static func limpar(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	personagem["log"] = []


static func _formatar_agora() -> String:
	var d := Time.get_datetime_dict_from_system()
	return "%02d/%02d %02d:%02d" % [
		int(d["day"]), int(d["month"]), int(d["hour"]), int(d["minute"])
	]


# Fallback para entradas antigas sem o campo "quando". O unix é UTC; o fuso
# local é somado para a data bater com o relógio do jogador.
static func _formatar_unix(instante: int) -> String:
	if instante <= 0:
		return "--/-- --:--"
	var fuso: Dictionary = Time.get_time_zone_from_system()
	var minutos := int(fuso.get("bias", 0))
	var d := Time.get_datetime_dict_from_unix_time(instante + minutos * 60)
	return "%02d/%02d %02d:%02d" % [
		int(d["day"]), int(d["month"]), int(d["hour"]), int(d["minute"])
	]
