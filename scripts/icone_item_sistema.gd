# Marco 30: linguagem visual dos itens.
# Converte categoria/raridade em chave de ícone, cor e texto de tooltip.
# É um sistema puro (sem nós) para poder ser testado headless e reutilizado
# pelo inventário, pelo mercado e pelo baú.
extends RefCounted

const Equipamento = preload("res://scripts/equipment_system.gd")

const CATEGORIAS := [
	"arma", "armadura", "acessorio", "consumivel",
	"material", "ferramenta", "achado", "outro",
]
const ROTULOS := {
	"arma": "Arma", "armadura": "Armadura", "acessorio": "Acessório",
	"consumivel": "Consumível", "material": "Material",
	"ferramenta": "Ferramenta", "achado": "Achado raro", "outro": "Item",
}
const CORES_CATEGORIA := {
	"arma": Color("9fc7ff"),
	"armadura": Color("e0b070"),
	"acessorio": Color("c79cff"),
	"consumivel": Color("8fe08a"),
	"material": Color("c9a06a"),
	"ferramenta": Color("ffb066"),
	"achado": Color("7fe6e0"),
	"outro": Color("c8c8c8"),
}
const ORDEM_CATEGORIA := {
	"arma": 0, "armadura": 1, "acessorio": 2, "consumivel": 3,
	"material": 4, "ferramenta": 5, "achado": 6, "outro": 7,
}


static func _sem_acento(texto: String) -> String:
	var saida := texto.strip_edges().to_lower()
	saida = saida.replace("á", "a").replace("à", "a").replace("ã", "a").replace("â", "a")
	saida = saida.replace("é", "e").replace("ê", "e").replace("í", "i").replace("ó", "o")
	saida = saida.replace("ô", "o").replace("õ", "o").replace("ú", "u").replace("ç", "c")
	return saida


# A ordem importa: "armadura" começa com "arma", então é testada antes.
static func normalizar_categoria(categoria: String) -> String:
	var c := _sem_acento(categoria)
	if c.contains("armadura") or c.contains("escudo") or c.contains("peitoral"):
		return "armadura"
	if c.contains("acessorio") or c.contains("anel") or c.contains("amuleto"):
		return "acessorio"
	if c.contains("consumivel") or c.contains("pocao") or c.contains("comida"):
		return "consumivel"
	if c.contains("ferramenta"):
		return "ferramenta"
	if c.contains("achado") or c.contains("reliquia") or c.contains("gema"):
		return "achado"
	if c.contains("arma") or c.contains("espada") or c.contains("machado") or c.contains("cajado"):
		return "arma"
	if c.contains("material") or c.contains("recurso"):
		return "material"
	return "outro"


static func categoria_de_item(item: Dictionary) -> String:
	var categoria := normalizar_categoria(str(item.get("categoria", "")))
	if categoria != "outro":
		return categoria
	var slot := str(item.get("slot", ""))
	if slot == "arma":
		return "arma"
	if slot == "armadura":
		return "armadura"
	if slot == "acessorio":
		return "acessorio"
	return "outro"


static func cor_raridade(raridade: String) -> Color:
	return Equipamento.cor_raridade(raridade)


static func cor_categoria(categoria: String) -> Color:
	return CORES_CATEGORIA.get(normalizar_categoria(categoria), CORES_CATEGORIA["outro"])


static func rotulo_categoria(categoria: String) -> String:
	return ROTULOS.get(normalizar_categoria(categoria), ROTULOS["outro"])


static func _bonus_texto(item: Dictionary) -> String:
	var partes: PackedStringArray = []
	var dano := float(item.get("dano", 0.0))
	if dano > 0.0:
		partes.append("Dano +%d" % roundi(dano))
	var defesa := float(item.get("defesa", 0.0))
	if defesa > 0.0:
		partes.append("Defesa +%d" % roundi(defesa))
	var nomes := {
		"forca": "Força", "destreza": "Destreza", "inteligencia": "Inteligência",
		"vitalidade": "Vitalidade", "sabedoria": "Sabedoria", "carisma": "Carisma",
	}
	var atributos: Dictionary = item.get("bonus_atributos", {})
	for atributo in atributos:
		partes.append("+%d %s" % [
			roundi(float(atributos[atributo])), str(nomes.get(atributo, atributo))
		])
	if int(item.get("requisito_nivel", 1)) > 1:
		partes.append("Requer nível %d" % int(item.get("requisito_nivel", 1)))
	for habilidade in item.get("habilidades", []):
		if habilidade is Dictionary:
			partes.append("Habilidade: %s" % str(habilidade.get("nome", "")))
	return "  |  ".join(partes)


static func texto_tooltip(item: Dictionary, quantidade: int = 0) -> String:
	if item.is_empty():
		return ""
	var linhas: PackedStringArray = []
	linhas.append(str(item.get("nome", "Item")))
	linhas.append("%s • %s" % [
		str(item.get("raridade", "Comum")), rotulo_categoria(categoria_de_item(item))
	])
	var descricao := str(item.get("descricao", ""))
	if not descricao.is_empty():
		linhas.append(descricao)
	var bonus := _bonus_texto(item)
	if not bonus.is_empty():
		linhas.append(bonus)
	if quantidade > 0:
		linhas.append("Quantidade: %d" % quantidade)
	return "\n".join(linhas)


static func filtrar_itens(itens: Array, filtro: String) -> Array:
	var alvo := normalizar_categoria(filtro)
	if filtro.is_empty() or filtro.to_lower() == "todos" or alvo == "outro" and filtro.to_lower() != "outro":
		return itens.duplicate()
	var resultado: Array = []
	for item in itens:
		if item is Dictionary and categoria_de_item(item) == alvo:
			resultado.append(item)
	return resultado


static func ordenar_itens(itens: Array, modo: String) -> Array:
	var copia := itens.duplicate()
	match modo:
		"raridade":
			copia.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ordem_a := Equipamento.ORDEM_RARIDADE.find(str(a.get("raridade", "")))
				var ordem_b := Equipamento.ORDEM_RARIDADE.find(str(b.get("raridade", "")))
				if ordem_a == ordem_b:
					return str(a.get("nome", "")) < str(b.get("nome", ""))
				return ordem_a > ordem_b
			)
		"quantidade":
			copia.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var qa := int(a.get("quantidade", 0))
				var qb := int(b.get("quantidade", 0))
				if qa == qb:
					return str(a.get("nome", "")) < str(b.get("nome", ""))
				return qa > qb
			)
		"categoria":
			copia.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ca := int(ORDEM_CATEGORIA.get(categoria_de_item(a), 99))
				var cb := int(ORDEM_CATEGORIA.get(categoria_de_item(b), 99))
				if ca == cb:
					return str(a.get("nome", "")) < str(b.get("nome", ""))
				return ca < cb
			)
		_:
			copia.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return str(a.get("nome", "")) < str(b.get("nome", ""))
			)
	return copia


static func categorias_presentes(itens: Array) -> Array:
	var vistas: Array = []
	for item in itens:
		if not item is Dictionary:
			continue
		var categoria := categoria_de_item(item)
		if not vistas.has(categoria):
			vistas.append(categoria)
	vistas.sort_custom(func(a: String, b: String) -> bool:
		return int(ORDEM_CATEGORIA.get(a, 99)) < int(ORDEM_CATEGORIA.get(b, 99))
	)
	return vistas


# Cobertura do catálogo: usado pelo teste para garantir que nenhum item
# ficou sem linguagem visual quando o catálogo crescer.
static func validar_catalogo(catalogo: Dictionary) -> Dictionary:
	var total := 0
	var por_categoria := {}
	for item in catalogo.get("itens", []):
		if not item is Dictionary:
			continue
		total += 1
		var categoria := categoria_de_item(item)
		por_categoria[categoria] = int(por_categoria.get(categoria, 0)) + 1
	return {"total": total, "por_categoria": por_categoria}
