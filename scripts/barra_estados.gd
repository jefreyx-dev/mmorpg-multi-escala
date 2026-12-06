# Marco 35: fichas de estado do HUD (bênção, maldição e estados negativos).
#
# Cada ficha mostra o ícone da escola + nome + tempo restante e uma borda de
# polaridade: verde-água para o que ajuda, coral para o que atrapalha. A cor
# nunca é o único sinal — o ícone e o nome sempre acompanham.
#
# A barra só reconstrói as fichas quando o conjunto de estados muda; o tempo
# restante é atualizado no lugar, porque o HUD a chama a cada frame.
extends HBoxContainer

const Icone = preload("res://scripts/icone_habilidade.gd")
const Prece = preload("res://scripts/prayer_system.gd")

const ALTURA_ICONE := 20.0
const COR_POSITIVA := Color("2fbfa0")
const COR_NEGATIVA := Color("ff5a5f")
const COR_FUNDO := Color(0.043, 0.055, 0.067, 0.92)
const COR_TEMPO := Color("8d9aab")

var _chaves: Array[String] = []
var _rotulos_tempo: Dictionary = {}


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Devolve os estados ativos na ordem em que aparecem no HUD.
static func chaves_ativas(personagem: Dictionary) -> Array[String]:
	var ativas: Array[String] = []
	if personagem.is_empty():
		return ativas
	var estados: Dictionary = personagem.get("estados", {})
	for chave in Icone.ESTADOS_NEGATIVOS:
		if bool(estados.get(chave, false)):
			ativas.append(chave)
	if not Prece.bencao_ativa(personagem).is_empty():
		ativas.append("bencao")
	if Prece.maldicao_ativa(personagem):
		ativas.append("maldicao")
	return ativas


static func segundos_restantes(personagem: Dictionary, chave: String, agora: float = -1.0) -> float:
	var instante := Time.get_unix_time_from_system() if agora < 0.0 else agora
	match chave:
		"bencao":
			var bencao: Dictionary = personagem.get("bencao", {})
			return maxf(0.0, float(bencao.get("expira_em", 0.0)) - instante)
		"maldicao":
			return maxf(0.0, float(personagem.get("maldicao_expira_em", 0.0)) - instante)
	return 0.0


func atualizar(personagem: Dictionary, agora: float = -1.0) -> void:
	var ativas := chaves_ativas(personagem)
	if ativas != _chaves:
		_reconstruir(ativas)
		_chaves = ativas
	for chave in _rotulos_tempo.keys():
		var texto := _tempo(segundos_restantes(personagem, chave, agora))
		var rotulo: Label = _rotulos_tempo[chave]
		rotulo.text = texto
		rotulo.visible = not texto.is_empty()
	visible = not ativas.is_empty()


func _reconstruir(chaves: Array[String]) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	_rotulos_tempo.clear()
	for chave in chaves:
		var ruim := chave != "bencao"
		var ficha := PanelContainer.new()
		ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ficha.add_theme_stylebox_override("panel", _estilo_ficha(ruim))
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 6)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ficha.add_child(linha)

		var imagem := TextureRect.new()
		imagem.texture = Icone.textura_estado(chave)
		imagem.custom_minimum_size = Vector2(ALTURA_ICONE, ALTURA_ICONE)
		imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		imagem.visible = imagem.texture != null
		linha.add_child(imagem)

		var nome := Label.new()
		nome.text = Icone.rotulo_estado(chave)
		nome.add_theme_font_size_override("font_size", 11)
		nome.add_theme_color_override("font_color", Icone.cor_estado(chave))
		nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(nome)

		var tempo := Label.new()
		tempo.add_theme_font_size_override("font_size", 11)
		tempo.add_theme_color_override("font_color", COR_TEMPO)
		tempo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tempo.visible = false
		linha.add_child(tempo)
		_rotulos_tempo[chave] = tempo

		add_child(ficha)


func _estilo_ficha(ruim: bool) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_FUNDO
	estilo.border_color = COR_NEGATIVA if ruim else COR_POSITIVA
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 5.0
	estilo.content_margin_right = 9.0
	estilo.content_margin_top = 2.0
	estilo.content_margin_bottom = 2.0
	return estilo


static func _tempo(segundos: float) -> String:
	if segundos <= 0.0:
		return ""
	var total := maxi(0, ceili(segundos))
	return "%d:%02d" % [total / 60, total % 60]
