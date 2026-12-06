# Áreas do mapa e mobs do mundo (Marco 15).
# Só concentra leitura de dados e consultas; o combate continua em combat.gd.
extends RefCounted

const ARQUIVO_AREAS := "res://data/areas.json"
const ARQUIVO_MOBS := "res://data/mobs.json"

static var _cache_areas: Dictionary = {}
static var _cache_mobs: Dictionary = {}


static func carregar_areas() -> Dictionary:
	if _cache_areas.is_empty():
		_cache_areas = _ler_json(ARQUIVO_AREAS)
	return _cache_areas


static func carregar_mobs() -> Dictionary:
	if _cache_mobs.is_empty():
		_cache_mobs = _ler_json(ARQUIVO_MOBS)
	return _cache_mobs


static func _ler_json(caminho: String) -> Dictionary:
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir " + caminho)
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	push_error("JSON inválido em " + caminho)
	return {}


static func listar_areas(dados: Dictionary) -> Array:
	return dados.get("areas", [])


static func listar_mobs(dados: Dictionary) -> Array:
	return dados.get("mobs", [])


static func obter_area(areas: Array, area_id: String) -> Dictionary:
	for entrada in areas:
		if entrada is Dictionary and str(entrada.get("id", "")) == area_id:
			return entrada
	return {}


# Área que contém o ponto. Se houver sobreposição, vence o centro mais próximo.
static func area_na_posicao(areas: Array, pos: Vector3) -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_distancia := INF
	for entrada in areas:
		if not entrada is Dictionary:
			continue
		var area: Dictionary = entrada
		var centro: Array = area.get("centro", [])
		if centro.size() < 2:
			continue
		var distancia := Vector2(pos.x - float(centro[0]), pos.z - float(centro[1])).length()
		if distancia <= float(area.get("raio", 0.0)) and distancia < melhor_distancia:
			melhor = area
			melhor_distancia = distancia
	return melhor


static func mobs_da_area(mobs: Array, area_id: String) -> Array:
	var lista: Array = []
	for entrada in mobs:
		if entrada is Dictionary and str(entrada.get("area", "")) == area_id:
			lista.append(entrada)
	return lista


static func total_spawns(mobs: Array) -> int:
	var total := 0
	for entrada in mobs:
		if entrada is Dictionary:
			total += entrada.get("spawns", []).size()
	return total


# Id estável usado no save de respawn (mob + índice do ponto de spawn).
static func id_spawn(mob_id: String, indice: int) -> String:
	return "%s:%d" % [mob_id, indice]


static func config_encontro(mob: Dictionary, spawn_id: String, cena_retorno: String) -> Dictionary:
	return {
		"id": spawn_id,
		"mob_id": str(mob.get("id", "")),
		# Cor e tipo visual são só para escolher a cena animada no combate;
		# vida, dano, XP, escala, nível e respawn continuam iguais.
		"cor": str(mob.get("cor", "9e3f3f")),
		"visual": str(mob.get("visual", "fera")),
		"nome": str(mob.get("nome", "Monstro")),
		"vida": maxi(1, int(mob.get("vida", 50))),
		"dano": maxi(1, int(mob.get("dano", 10))),
		"recompensa_xp": maxi(0, int(mob.get("recompensa_xp", 0))),
		"escala": clampf(float(mob.get("escala", 1.0)), 0.5, 5.0),
		"nivel": maxi(1, int(mob.get("nivel", 1))),
		"tipo": "mundo",
		"respawn": maxf(1.0, float(mob.get("respawn", 30.0))),
		"cena_retorno": cena_retorno,
	}
