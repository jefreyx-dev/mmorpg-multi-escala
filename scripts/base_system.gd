# Base e farm (Marco 19).
# Regras puras dos canteiros da base do jogador: plantar, crescer em tempo
# real, colher e render XP/achado raro de Agricultura. Sem cena e sem UI:
# o painel e o visual da base vivem em main.gd e base.gd.
extends RefCounted

const ARQUIVO_DADOS := "res://data/base.json"
const Inventario = preload("res://scripts/inventory_system.gd")
const Profissoes = preload("res://scripts/profession_system.gd")
const Treinador = preload("res://scripts/profession_training_system.gd")

const ESTADOS_VALIDOS := ["vazio", "crescendo", "pronto"]

static var _cache: Dictionary = {}


static func carregar_dados() -> Dictionary:
	if _cache.is_empty():
		var arquivo := FileAccess.open(ARQUIVO_DADOS, FileAccess.READ)
		if arquivo == null:
			push_error("Não foi possível abrir res://data/base.json")
			return {}
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_cache = dados
		else:
			push_error("Os dados da base contêm JSON inválido.")
	return _cache


static func culturas(dados: Dictionary) -> Array:
	var lista: Array = dados.get("culturas", [])
	return lista


static func cultura(dados: Dictionary, cultura_id: String) -> Dictionary:
	for entrada in culturas(dados):
		if entrada is Dictionary and str(entrada.get("id", "")) == cultura_id:
			return entrada
	return {}


# Garante a base em qualquer save, inclusive os anteriores ao Marco 19.
# Na primeira vez entrega 1 semente de cada cultura para o ciclo começar.
static func normalizar_personagem(personagem: Dictionary, catalogo: Dictionary = {}) -> void:
	if personagem.is_empty():
		return
	var dados := carregar_dados()
	var base_variant: Variant = personagem.get("base", {})
	var base: Dictionary = base_variant if base_variant is Dictionary else {}
	var quantidade := maxi(1, int(dados.get("canteiros_iniciais", 4)))
	var canteiros_variant: Variant = base.get("canteiros", [])
	var canteiros: Array = canteiros_variant if canteiros_variant is Array else []
	while canteiros.size() < quantidade:
		canteiros.append({
			"estado": "vazio", "cultura": "",
			"plantado_em": 0.0, "pronto_em": 0.0
		})
	for i in canteiros.size():
		var c_variant: Variant = canteiros[i]
		var c: Dictionary = c_variant if c_variant is Dictionary else {}
		if not ESTADOS_VALIDOS.has(str(c.get("estado", "vazio"))):
			c = {"estado": "vazio", "cultura": "", "plantado_em": 0.0, "pronto_em": 0.0}
		c["estado"] = str(c.get("estado", "vazio"))
		c["cultura"] = str(c.get("cultura", ""))
		c["plantado_em"] = maxf(0.0, float(c.get("plantado_em", 0.0)))
		c["pronto_em"] = maxf(0.0, float(c.get("pronto_em", 0.0)))
		canteiros[i] = c
	base["canteiros"] = canteiros
	base["nivel"] = maxi(1, int(base.get("nivel", 1)))
	if not bool(base.get("sementes_iniciais_entregues", false)):
		var cat := catalogo if not catalogo.is_empty() else Inventario.carregar_catalogo()
		var iniciais: Dictionary = dados.get("sementes_iniciais", {})
		var entregou := false
		for item_id in iniciais:
			if Inventario.adicionar_item(personagem, str(item_id), int(iniciais[item_id]), cat):
				entregou = true
		if entregou:
			base["sementes_iniciais_entregues"] = true
	personagem["base"] = base


static func canteiros(personagem: Dictionary) -> Array:
	var base_variant: Variant = personagem.get("base", {})
	var base: Dictionary = base_variant if base_variant is Dictionary else {}
	var canteiros_variant: Variant = base.get("canteiros", [])
	return canteiros_variant if canteiros_variant is Array else []


# Estado calculado na hora: "crescendo" vira "pronto" quando o relógio passa.
static func estado_canteiro(personagem: Dictionary, indice: int, agora: float) -> Dictionary:
	var lista := canteiros(personagem)
	if indice < 0 or indice >= lista.size():
		return {
			"indice": indice, "estado": "vazio", "cultura": "",
			"nome": "", "restante": 0.0, "progresso": 0.0
		}
	var c_variant: Variant = lista[indice]
	var c: Dictionary = c_variant if c_variant is Dictionary else {}
	var estado := str(c.get("estado", "vazio"))
	var cultura_id := str(c.get("cultura", ""))
	var info := cultura(carregar_dados(), cultura_id)
	var tempo := maxf(0.001, float(info.get("tempo", 1.0)))
	var plantado := float(c.get("plantado_em", 0.0))
	var pronto := float(c.get("pronto_em", 0.0))
	var restante := maxf(0.0, pronto - agora)
	var progresso := clampf((agora - plantado) / tempo, 0.0, 1.0)
	if estado == "crescendo" and restante <= 0.0:
		estado = "pronto"
	return {
		"indice": indice,
		"estado": estado,
		"cultura": cultura_id,
		"nome": str(info.get("nome", cultura_id)),
		"restante": restante,
		"progresso": progresso,
	}


# Planta consumindo 1 unidade da própria colheita como semente.
static func plantar(personagem: Dictionary, indice: int, cultura_id: String,
		catalogo: Dictionary, agora: float) -> Dictionary:
	var lista := canteiros(personagem)
	if indice < 0 or indice >= lista.size():
		return {"ok": false, "texto": "Canteiro inválido."}
	if str(estado_canteiro(personagem, indice, agora).get("estado", "")) != "vazio":
		return {"ok": false, "texto": "Este canteiro ainda não está vazio."}
	var info := cultura(carregar_dados(), cultura_id)
	if info.is_empty():
		return {"ok": false, "texto": "Cultura desconhecida."}
	if not Inventario.remover_item(personagem, cultura_id, 1):
		return {
			"ok": false,
			"texto": "Você precisa de 1 %s para usar como semente." % str(info.get("nome", cultura_id)),
		}
	var c_variant: Variant = lista[indice]
	var c: Dictionary = c_variant if c_variant is Dictionary else {}
	c["estado"] = "crescendo"
	c["cultura"] = cultura_id
	c["plantado_em"] = agora
	c["pronto_em"] = agora + float(info.get("tempo", 1.0))
	lista[indice] = c
	_gravar_canteiros(personagem, lista)
	return {
		"ok": true,
		"texto": "Plantou %s. Faltam %s." % [
			str(info.get("nome", cultura_id)),
			formatar_tempo(float(info.get("tempo", 1.0))),
		],
	}


# Colhe quando o relógio passou. O rendimento usa o multiplicador de
# Agricultura (raça, ferramenta e nível); o achado raro é o mesmo do farm.
static func colher(personagem: Dictionary, indice: int, dados_profissoes: Dictionary,
		catalogo: Dictionary, agora: float, rng: RandomNumberGenerator = null) -> Dictionary:
	var estado := estado_canteiro(personagem, indice, agora)
	if str(estado.get("estado", "")) != "pronto":
		return {
			"ok": false,
			"texto": "Ainda não está pronto. Faltam %s." % formatar_tempo(float(estado.get("restante", 0.0))),
		}
	var cultura_id := str(estado.get("cultura", ""))
	var info := cultura(carregar_dados(), cultura_id)
	if info.is_empty():
		return {"ok": false, "texto": "Cultura inválida."}
	var multiplicador := Profissoes.multiplicador_coleta(personagem, dados_profissoes, "agricultura")
	var quantidade := maxi(1, roundi(float(info.get("rendimento_base", 1)) * multiplicador))
	if not Inventario.adicionar_item(personagem, cultura_id, quantidade, catalogo):
		return {"ok": false, "texto": "Não foi possível guardar a colheita."}

	var gerador: RandomNumberGenerator = rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		gerador.randomize()
	var achado := Profissoes.sortear_achado(personagem, dados_profissoes, "agricultura", catalogo, gerador)
	if not achado.is_empty():
		Inventario.adicionar_item(personagem, str(achado.get("id", "")), 1, catalogo)
	var treino := Treinador.adicionar_xp(personagem, "agricultura", Treinador.XP_BASE_COLETA)

	var lista := canteiros(personagem)
	var c_variant: Variant = lista[indice]
	var c: Dictionary = c_variant if c_variant is Dictionary else {}
	c["estado"] = "vazio"
	c["cultura"] = ""
	c["plantado_em"] = 0.0
	c["pronto_em"] = 0.0
	lista[indice] = c
	_gravar_canteiros(personagem, lista)

	var texto := "Colheu %d× %s." % [quantidade, str(info.get("nome", cultura_id))]
	if not achado.is_empty():
		texto += " Achado raro: %s!" % str(achado.get("nome", ""))
	if bool(treino.get("subiu", false)):
		texto += " Agricultura subiu para o nível %d!" % int(treino.get("nivel", 1))
	return {
		"ok": true, "texto": texto, "quantidade": quantidade,
		"cultura": cultura_id, "achado": achado, "treino": treino,
		"multiplicador": multiplicador,
	}


static func formatar_tempo(segundos: float) -> String:
	var total := maxi(0, ceili(segundos))
	if total >= 60:
		return "%dm %02ds" % [floori(float(total) / 60.0), total % 60]
	return "%ds" % total


static func _gravar_canteiros(personagem: Dictionary, lista: Array) -> void:
	var base_variant: Variant = personagem.get("base", {})
	var base: Dictionary = base_variant if base_variant is Dictionary else {}
	base["canteiros"] = lista
	personagem["base"] = base
