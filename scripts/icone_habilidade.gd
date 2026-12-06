# Marco 35: ícones de habilidade e de estado no estilo 2D.
#
# Os SVGs ficam em assets/ui/icons/ (habilidade_<tipo>.svg e estado_<chave>.svg)
# e são rasterizados em runtime, com cache. Se o arquivo faltar, a textura é
# null e a UI simplesmente não mostra ícone — nada quebra.
#
# A fonte de arte é tools/arte/gerar_habilidades_2d.py; as regras de estilo
# estão em docs/ESTILO_2D_E_UI.md.
extends RefCounted

const PASTA := "res://assets/ui/icons/"

const TIPOS := ["dano", "defesa", "cura", "buff", "utilidade", "especifica", "mista"]
const ESTADOS := ["bencao", "maldicao", "sangramento", "envenenado", "cansado", "sono"]
const ESTADOS_NEGATIVOS := ["sangramento", "envenenado", "cansado", "sono"]

const ROTULOS_TIPO := {
	"dano": "Dano",
	"defesa": "Defesa",
	"cura": "Cura",
	"buff": "Buff",
	"utilidade": "Utilidade",
	"especifica": "Específica",
	"mista": "Mista",
}

const ROTULOS_ESTADO := {
	"bencao": "Bênção",
	"maldicao": "Maldição",
	"sangramento": "Sangramento",
	"envenenado": "Envenenado",
	"cansado": "Cansado",
	"sono": "Sono",
}

# Mesmas cores de docs/ESTILO_2D_E_UI.md, para a UI tingir molduras e textos.
const CORES_TIPO := {
	"dano": Color("ff5a5f"),
	"defesa": Color("7fa8ff"),
	"cura": Color("2fbfa0"),
	"buff": Color("9bd94a"),
	"utilidade": Color("4fe6df"),
	"especifica": Color("b06bff"),
	"mista": Color("ffb066"),
}

const CORES_ESTADO := {
	"bencao": Color("ffe6b8"),
	"maldicao": Color("ff2e88"),
	"sangramento": Color("ff5a5f"),
	"envenenado": Color("5fe08a"),
	"cansado": Color("8fae5a"),
	"sono": Color("93b6ff"),
}

static var _cache: Dictionary = {}


# O catálogo grava "específica" com acento; o arquivo não tem acento.
static func normalizar_tipo(tipo: String) -> String:
	var chave := tipo.strip_edges().to_lower().replace("í", "i").replace(" ", "_")
	if not TIPOS.has(chave):
		return "utilidade"
	return chave


static func tipo_de_habilidade(habilidade: Dictionary) -> String:
	var tipo := str(habilidade.get("tipo", habilidade.get("escola", "")))
	if tipo.is_empty():
		var efeito := str(habilidade.get("efeito", ""))
		if efeito == "dano" or efeito == "dano_area":
			return "dano"
		if efeito == "cura" or efeito == "cura_area":
			return "cura"
		if efeito == "defesa" or efeito == "escudo":
			return "defesa"
		if efeito == "buff":
			return "buff"
	return normalizar_tipo(tipo)


static func textura_tipo(tipo: String) -> Texture2D:
	return _textura("habilidade_%s.svg" % normalizar_tipo(tipo))


static func textura_estado(chave: String) -> Texture2D:
	if not ESTADOS.has(chave):
		return null
	return _textura("estado_%s.svg" % chave)


static func cor_tipo(tipo: String) -> Color:
	return CORES_TIPO.get(normalizar_tipo(tipo), Color("d8d2c4"))


static func cor_estado(chave: String) -> Color:
	return CORES_ESTADO.get(chave, Color("d8d2c4"))


static func rotulo_tipo(tipo: String) -> String:
	return ROTULOS_TIPO.get(normalizar_tipo(tipo), "Habilidade")


static func rotulo_estado(chave: String) -> String:
	return ROTULOS_ESTADO.get(chave, chave.capitalize())


static func _textura(arquivo: String) -> Texture2D:
	if _cache.has(arquivo):
		return _cache[arquivo] as Texture2D
	var textura: Texture2D = null
	var caminho := PASTA + arquivo
	if FileAccess.file_exists(caminho):
		var bytes := FileAccess.get_file_as_bytes(caminho)
		if not bytes.is_empty():
			var imagem := Image.new()
			# 2x para o ícone continuar limpo em 48-64 px.
			if imagem.load_svg_from_buffer(bytes, 2.0) == OK:
				textura = ImageTexture.create_from_image(imagem)
	_cache[arquivo] = textura
	return textura
