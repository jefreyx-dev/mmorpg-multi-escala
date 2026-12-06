# Carrega data/mob_visuals.json e cria o visual animado de cada mob.
#
# O JSON guarda, por mob: a cena reutilizável, o modelo original (para
# documentação), a escala, a direção frontal e os nomes reais das
# animações. O combate usa este catálogo para instanciar o MobVisual certo.
class_name MobVisuals
extends RefCounted

const CAMINHO_JSON := "res://data/mob_visuals.json"
const CENA_PADRAO := "res://scenes/enemies/InimigoHumano.tscn"

static var _dados: Dictionary = {}
static var _carregado := false


static func carregar() -> Dictionary:
	if _carregado:
		return _dados
	_carregado = true
	if not FileAccess.file_exists(CAMINHO_JSON):
		push_warning("mob_visuals.json não encontrado: %s" % CAMINHO_JSON)
		return _dados
	var arquivo := FileAccess.open(CAMINHO_JSON, FileAccess.READ)
	if arquivo == null:
		push_warning("Falha ao abrir mob_visuals.json")
		return _dados
	var texto := arquivo.get_as_text()
	arquivo.close()
	var raiz: Variant = JSON.parse_string(texto)
	if raiz is Dictionary:
		_dados = raiz
	else:
		push_warning("mob_visuals.json inválido")
	return _dados


static func recarregar() -> Dictionary:
	_carregado = false
	_dados.clear()
	return carregar()


static func dados_para(mob_id: String) -> Dictionary:
	carregar()
	if _dados.has(mob_id) and _dados[mob_id] is Dictionary:
		return _dados[mob_id] as Dictionary
	return {}


static func tem_visual(mob_id: String) -> bool:
	return not dados_para(mob_id).is_empty()


static func caminho_cena(mob_id: String) -> String:
	var dados := dados_para(mob_id)
	var caminho := str(dados.get("scene", CENA_PADRAO))
	if caminho.is_empty() or not ResourceLoader.exists(caminho):
		return CENA_PADRAO
	return caminho


static func cena_para(mob_id: String) -> PackedScene:
	var caminho := caminho_cena(mob_id)
	var cena := load(caminho) as PackedScene
	if cena == null and caminho != CENA_PADRAO:
		cena = load(CENA_PADRAO) as PackedScene
	return cena


# Instancia o visual do mob e aplica os dados do JSON antes de entrar na
# árvore. Assim o _ready do MobVisual já encontra escala/cor/animações.
static func instanciar(mob_id: String, cor_mob: Color = Color.WHITE) -> Node3D:
	var cena := cena_para(mob_id)
	if cena == null:
		return null
	var no := cena.instantiate() as Node3D
	if no == null:
		return null
	var dados := dados_para(mob_id)
	if no.has_method("configurar_visual"):
		no.call("configurar_visual", dados, cor_mob)
	else:
		_aplicar_propriedades(no, dados, cor_mob)
	return no


# Compatibilidade: cenas antigas que não têm configurar_visual mas expõem
# as mesmas propriedades exportadas.
static func _aplicar_propriedades(no: Node3D, dados: Dictionary, cor_mob: Color) -> void:
	if dados.has("animations") and no.get("anim_names") != null:
		no.set("anim_names", dados["animations"])
	if dados.has("scale") and no.get("visual_scale") != null:
		no.set("visual_scale", float(dados["scale"]))
	if no.get("facing_forward") != null:
		no.set("facing_forward", facing_para(dados.get("facing_forward", "-Z")))
	var texto_tint := str(dados.get("tint", "__manter__"))
	if no.get("tint") != null and no.get("use_tint") != null:
		if texto_tint == "__manter__":
			if cor_mob != Color.WHITE:
				no.set("tint", cor_mob)
				no.set("use_tint", true)
		elif texto_tint == "":
			no.set("use_tint", false)
		elif Color.html_is_valid(texto_tint):
			no.set("tint", Color(texto_tint))
			no.set("use_tint", true)


# Converte o campo facing_forward do JSON ("+Z", "-Z", [x,y,z]...) em Vector3.
static func facing_para(valor: Variant) -> Vector3:
	if valor is Vector3:
		return valor
	if valor is Array and (valor as Array).size() >= 3:
		var lista: Array = valor
		return Vector3(float(lista[0]), float(lista[1]), float(lista[2]))
	var texto := str(valor).strip_edges().to_upper()
	match texto:
		"+Z", "Z", "FRENTE_Z":
			return Vector3(0.0, 0.0, 1.0)
		"-Z", "Z_NEGATIVO", "FRENTE", "FORWARD":
			return Vector3(0.0, 0.0, -1.0)
		"+X":
			return Vector3(1.0, 0.0, 0.0)
		"-X":
			return Vector3(-1.0, 0.0, 0.0)
	return Vector3(0.0, 0.0, -1.0)


# Lista os ids mapeados (útil para testes e para o painel de depuração).
static func ids() -> Array:
	carregar()
	return _dados.keys()
