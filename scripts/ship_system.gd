# Nave e voo em terceira pessoa (Marco 26).
# A nave é a ponte para o núcleo galáctico da Fase 3: só um Deus
# (Ascensão concluída) pode pilotá-la. Este sistema guarda os dados da
# nave e a viagem no save; a cena e o voo ficam em ship_flight.gd e
# scenes/ShipFlight.tscn.
extends RefCounted

const ARQUIVO_DADOS := "res://data/nave.json"
const ARQUIVO_GALAXIA := "res://data/galaxia.json"
const CENA_RETORNO := "res://scenes/Main.tscn"
const Ascensao = preload("res://scripts/ascension_system.gd")

static var _cache: Dictionary = {}
static var _cache_galaxia: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/nave.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados da nave contêm JSON inválido.")
	return _cache


static func nave(dados: Dictionary) -> Dictionary:
	var bruto: Variant = dados.get("nave", {})
	var resultado: Dictionary = bruto if bruto is Dictionary else {}
	return resultado


static func regra(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = dados.get("regras", {})
	return float(regras.get(chave, padrao))


static func texto(dados: Dictionary, chave: String) -> String:
	var textos: Dictionary = dados.get("textos", {})
	return str(textos.get(chave, ""))


# --- Mapa galáctico (Marco 27) ---
# O mapa e a rota ao núcleo são dados separados da nave para o Marco 28
# poder acrescentar o encontro com o Supremo sem mexer no voo.
static func carregar_galaxia() -> Dictionary:
	if _cache_galaxia.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_GALAXIA, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/galaxia.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache_galaxia = dados
		else:
			push_error("Os dados da galáxia contêm JSON inválido.")
	return _cache_galaxia


static func galaxia(dados: Dictionary) -> Dictionary:
	var bruto: Variant = dados.get("galaxia", {})
	var resultado: Dictionary = bruto if bruto is Dictionary else {}
	return resultado


static func regra_galaxia(dados: Dictionary, chave: String, padrao: float = 0.0) -> float:
	var regras: Dictionary = galaxia(dados).get("regras", {})
	return float(regras.get(chave, padrao))


static func texto_galaxia(dados: Dictionary, chave: String) -> String:
	var textos: Dictionary = galaxia(dados).get("textos", {})
	return str(textos.get(chave, ""))


# Devolve todos os nós do mapa (núcleo, planetas e paradas) por id.
static func nos_galaxia(dados: Dictionary) -> Dictionary:
	var g := galaxia(dados)
	var resultado: Dictionary = {}
	var nucleo: Variant = g.get("nucleo", {})
	if nucleo is Dictionary:
		resultado[str(nucleo.get("id", ""))] = nucleo
	for chave_lista in ["planetas", "nos"]:
		var lista: Variant = g.get(chave_lista, [])
		if lista is Array:
			for item in lista:
				if item is Dictionary:
					resultado[str(item.get("id", ""))] = item
	return resultado


static func rota_nucleo(dados: Dictionary) -> Array:
	var g := galaxia(dados)
	var rota: Variant = g.get("rota", [])
	return rota if rota is Array else []


# Garante o estado da nave em qualquer save, inclusive nos anteriores.
# "viagens" conta os lançamentos concluídos; a distância é acumulada.
static func normalizar_personagem(personagem: Dictionary) -> void:
	if personagem.is_empty():
		return
	var bruto: Variant = personagem.get("nave", {})
	var estado: Dictionary = bruto.duplicate(true) if bruto is Dictionary else {}
	estado["viagens"] = maxi(0, int(estado.get("viagens", 0)))
	estado["distancia_total"] = maxf(0.0, float(estado.get("distancia_total", 0.0)))
	estado["ultima_distancia"] = maxf(0.0, float(estado.get("ultima_distancia", 0.0)))
	estado["ultima_viagem_em"] = maxi(0, int(estado.get("ultima_viagem_em", 0)))
	estado["velocidade_maxima"] = maxf(0.0, float(estado.get("velocidade_maxima", 0.0)))
	estado["nucleo_alcancado"] = bool(estado.get("nucleo_alcancado", false))
	estado["rota"] = str(estado.get("rota", ""))
	estado["ultima_rota_em"] = maxi(0, int(estado.get("ultima_rota_em", 0)))
	var visitados: Variant = estado.get("nos_visitados", [])
	var lista_visitados: Array[String] = []
	if visitados is Array:
		for item in visitados:
			var texto_no := str(item)
			if not texto_no.is_empty() and not lista_visitados.has(texto_no):
				lista_visitados.append(texto_no)
	estado["nos_visitados"] = lista_visitados
	personagem["nave"] = estado


static func estado(personagem: Dictionary) -> Dictionary:
	var bruto: Variant = personagem.get("nave", {})
	var resultado: Dictionary = bruto if bruto is Dictionary else {}
	return resultado


# A nave só é liberada depois da Ascensão: é o Deus que chega ao núcleo.
static func disponivel(personagem: Dictionary) -> bool:
	return not personagem.is_empty() and Ascensao.concluida(personagem)


static func pode_lancar(personagem: Dictionary, dados: Dictionary = {}) -> Dictionary:
	var dados_nave := dados if not dados.is_empty() else carregar_dados()
	var info := nave(dados_nave)
	var nome := str(info.get("nome", "Nave"))
	if personagem.is_empty():
		return {
			"ok": false,
			"texto": "Crie um personagem para pilotar a nave.",
			"nave": info,
		}
	if not disponivel(personagem):
		return {
			"ok": false,
			"texto": texto(dados_nave, "bloqueada"),
			"nave": info,
		}
	var aviso := texto(dados_nave, "pronta")
	if aviso.is_empty():
		aviso = "%s pronta. Pressione L para lançar." % nome
	return {"ok": true, "texto": aviso, "nave": info}


# Chamado quando a nave volta ao planeta. A viagem é registrada uma vez.
static func registrar_viagem(personagem: Dictionary, distancia: float,
		em: int = 0, velocidade_maxima: float = 0.0) -> Dictionary:
	if personagem.is_empty():
		return {}
	normalizar_personagem(personagem)
	var estado_atual := estado(personagem).duplicate(true)
	var percorrida := maxf(0.0, distancia)
	estado_atual["viagens"] = int(estado_atual.get("viagens", 0)) + 1
	estado_atual["distancia_total"] = float(estado_atual.get("distancia_total", 0.0)) + percorrida
	estado_atual["ultima_distancia"] = percorrida
	estado_atual["ultima_viagem_em"] = em if em > 0 else int(Time.get_unix_time_from_system())
	estado_atual["velocidade_maxima"] = maxf(
		float(estado_atual.get("velocidade_maxima", 0.0)),
		maxf(0.0, velocidade_maxima)
	)
	personagem["nave"] = estado_atual
	return estado_atual


static func pode_abrir_mapa(personagem: Dictionary) -> bool:
	return disponivel(personagem)


# Marca uma parada da rota. Chegar ao núcleo grava nucleo_alcancado.
static func registrar_rota(personagem: Dictionary, no_id: String, em: int = 0) -> Dictionary:
	if personagem.is_empty():
		return {}
	normalizar_personagem(personagem)
	var estado_atual := estado(personagem).duplicate(true)
	var visitados: Array = estado_atual.get("nos_visitados", [])
	if not visitados.has(no_id):
		visitados.append(no_id)
	estado_atual["nos_visitados"] = visitados
	estado_atual["rota"] = no_id
	estado_atual["ultima_rota_em"] = em if em > 0 else int(Time.get_unix_time_from_system())
	if no_id == "nucleo":
		estado_atual["nucleo_alcancado"] = true
	personagem["nave"] = estado_atual
	return estado_atual


static func texto_mapa_hud(personagem: Dictionary) -> String:
	if not disponivel(personagem):
		return ""
	normalizar_personagem(personagem)
	var estado_atual := estado(personagem)
	if bool(estado_atual.get("nucleo_alcancado", false)):
		return "Mapa galáctico (M): núcleo alcançado"
	return "Mapa galáctico (M): rota ao núcleo"


static func formatar_distancia(metros: float) -> String:
	if metros >= 1000.0:
		return "%.1f km" % (metros / 1000.0)
	return "%d m" % roundi(metros)


static func texto_status(personagem: Dictionary, dados: Dictionary = {}) -> String:
	var dados_nave := dados if not dados.is_empty() else carregar_dados()
	var info := nave(dados_nave)
	var nome := str(info.get("nome", "Nave"))
	if not disponivel(personagem):
		return texto(dados_nave, "bloqueada")
	normalizar_personagem(personagem)
	var estado_atual := estado(personagem)
	var nucleo := "alcançado" if bool(estado_atual.get("nucleo_alcancado", false)) else "pendente"
	return "%s pronta. Viagens: %d  |  Distância: %s  |  Núcleo: %s" % [
		nome,
		int(estado_atual.get("viagens", 0)),
		formatar_distancia(float(estado_atual.get("distancia_total", 0.0))),
		nucleo,
	]


# Linha curta usada no HUD do mundo (só aparece para Deuses).
static func texto_hud(personagem: Dictionary, dados: Dictionary = {}) -> String:
	if not disponivel(personagem):
		return ""
	var dados_nave := dados if not dados.is_empty() else carregar_dados()
	var info := nave(dados_nave)
	var nome := str(info.get("nome", "Nave"))
	normalizar_personagem(personagem)
	var estado_atual := estado(personagem)
	return "Nave (L): %s  |  viagens: %d  |  distância: %s" % [
		nome,
		int(estado_atual.get("viagens", 0)),
		formatar_distancia(float(estado_atual.get("distancia_total", 0.0))),
	]
