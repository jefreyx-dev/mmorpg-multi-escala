# Marco 30: ícone vetorial de item, desenhado em tempo real.
# Não depende de arquivos de arte: cada categoria ganha um glifo medieval e
# cada raridade ganha uma moldura colorida. Assim o inventário continua legível
# mesmo quando novos itens são adicionados ao catálogo.
#
# Marco 30 / estilo 2D: quando o SVG da categoria existe em
# res://assets/ui/icons/, ele é rasterizado em runtime (Image.load_svg_from_buffer)
# e desenhado sobre a célula. O desenho procedural abaixo continua como fallback,
# então o inventário nunca fica sem ícone.
extends Control

const Sistema := preload("res://scripts/icone_item_sistema.gd")
const PASTA_ICONES := "res://assets/ui/icons/"

static var _cache_texturas: Dictionary = {}

var item_id := ""
var categoria := "outro"
var raridade := "Comum"
var quantidade := 0
var _cor_raridade := Color("b8b8b8")
var _cor_categoria := Color("c8c8c8")


func _ready() -> void:
	custom_minimum_size = Vector2(52.0, 52.0)
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE


func configurar(item: Dictionary, qtd: int = 0) -> void:
	item_id = str(item.get("id", ""))
	categoria = Sistema.categoria_de_item(item)
	raridade = str(item.get("raridade", "Comum"))
	quantidade = maxi(0, qtd)
	_cor_raridade = Sistema.cor_raridade(raridade)
	_cor_categoria = Sistema.cor_categoria(categoria)
	tooltip_text = Sistema.texto_tooltip(item, quantidade)
	queue_redraw()


func _draw() -> void:
	var lado := minf(size.x, size.y)
	if lado <= 0.0:
		lado = 52.0
	var caixa := Rect2(Vector2(2.0, 2.0), Vector2(lado - 4.0, lado - 4.0))
	# Fundo em duas chapas (cel de interface) + moldura da raridade.
	draw_rect(caixa, Color(0.045, 0.05, 0.065, 0.96), true)
	draw_rect(Rect2(caixa.position, Vector2(caixa.size.x, caixa.size.y * 0.42)),
		Color(1.0, 1.0, 1.0, 0.03), true)
	draw_rect(caixa, _cor_raridade, false, 2.0)
	var interno := caixa.grow(-5.0)
	draw_rect(interno, Color(_cor_categoria, 0.10), true)
	# Halo frio atrás do item: separa a silhueta do fundo escuro.
	draw_circle(Vector2(lado * 0.5, lado * 0.55), lado * 0.30,
		Color(_cor_categoria, 0.10))

	var centro := Vector2(lado * 0.5, lado * 0.5)
	var escala := lado * 0.30
	var textura := _textura_categoria(categoria)
	if textura != null:
		draw_texture_rect(textura, caixa.grow(-6.0), false)
	else:
		match categoria:
			"arma":
				_desenhar_arma(centro, escala)
			"armadura":
				_desenhar_armadura(centro, escala)
			"acessorio":
				_desenhar_acessorio(centro, escala)
			"consumivel":
				_desenhar_consumivel(centro, escala)
			"material":
				_desenhar_material(centro, escala)
			"ferramenta":
				_desenhar_ferramenta(centro, escala)
			"achado":
				_desenhar_achado(centro, escala)
			_:
				_desenhar_saco(centro, escala)

	# Canto de raridade: um pequeno losango no canto superior direito.
	var canto := Vector2(lado - 9.0, 9.0)
	var losango := PackedVector2Array([
		canto + Vector2(0.0, -4.0), canto + Vector2(4.0, 0.0),
		canto + Vector2(0.0, 4.0), canto + Vector2(-4.0, 0.0),
	])
	draw_colored_polygon(losango, _cor_raridade)

	# Selo de quantidade (sem texto para não depender de fonte no headless).
	if quantidade > 1:
		var selo := Vector2(lado - 11.0, lado - 11.0)
		draw_circle(selo, 7.5, Color(0.02, 0.02, 0.03, 0.92))
		draw_arc(selo, 7.5, 0.0, TAU, 20, _cor_raridade, 1.5, true)


static func _textura_categoria(cat: String) -> Texture2D:
	if _cache_texturas.has(cat):
		return _cache_texturas[cat] as Texture2D
	var caminho := PASTA_ICONES + "icone_%s.svg" % cat
	var textura: Texture2D = null
	if FileAccess.file_exists(caminho):
		var bytes := FileAccess.get_file_as_bytes(caminho)
		if not bytes.is_empty():
			var imagem := Image.new()
			if imagem.load_svg_from_buffer(bytes, 2.0) == OK:
				textura = ImageTexture.create_from_image(imagem)
	_cache_texturas[cat] = textura
	return textura


func _desenhar_arma(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	# Lâmina diagonal.
	draw_line(centro + Vector2(-e * 0.75, e * 0.75), centro + Vector2(e * 0.72, -e * 0.78), cor, 4.0, true)
	draw_line(centro + Vector2(-e * 0.55, e * 0.55), centro + Vector2(e * 0.9, -e * 0.92), Color(cor, 0.35), 1.5, true)
	# Guarda e punho.
	draw_line(centro + Vector2(-e * 0.25, e * 0.95), centro + Vector2(e * 0.45, e * 0.25), cor, 3.0, true)
	draw_line(centro + Vector2(-e * 0.9, e * 0.35), centro + Vector2(-e * 0.35, e * 0.9), cor, 3.0, true)
	draw_circle(centro + Vector2(-e * 0.92, e * 0.92), 2.6, cor)


func _desenhar_armadura(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	var escudo := PackedVector2Array([
		centro + Vector2(-e * 0.8, -e * 0.85),
		centro + Vector2(e * 0.8, -e * 0.85),
		centro + Vector2(e * 0.62, e * 0.35),
		centro + Vector2(0.0, e * 0.95),
		centro + Vector2(-e * 0.62, e * 0.35),
	])
	draw_colored_polygon(escudo, Color(cor, 0.22))
	draw_polyline(PackedVector2Array([
		escudo[0], escudo[1], escudo[2], escudo[3], escudo[4], escudo[0],
	]), cor, 2.4, true)
	draw_line(centro + Vector2(0.0, -e * 0.75), centro + Vector2(0.0, e * 0.55), Color(cor, 0.85), 2.0, true)
	draw_line(centro + Vector2(-e * 0.48, -e * 0.18), centro + Vector2(e * 0.48, -e * 0.18), Color(cor, 0.85), 2.0, true)


func _desenhar_acessorio(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	draw_circle(centro, e * 0.62, Color(cor, 0.16))
	draw_arc(centro, e * 0.62, 0.0, TAU, 28, cor, 3.4, true)
	# Pedra central.
	var gema := PackedVector2Array([
		centro + Vector2(0.0, -e * 0.9), centro + Vector2(e * 0.28, -e * 0.58),
		centro + Vector2(0.0, -e * 0.3), centro + Vector2(-e * 0.28, -e * 0.58),
	])
	draw_colored_polygon(gema, Color(cor, 0.95))


func _desenhar_consumivel(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	# Gargalo e corpo do frasco.
	draw_rect(Rect2(centro + Vector2(-e * 0.18, -e * 0.95), Vector2(e * 0.36, e * 0.42)), Color(cor, 0.75), true)
	var corpo := PackedVector2Array([
		centro + Vector2(-e * 0.22, -e * 0.55),
		centro + Vector2(e * 0.22, -e * 0.55),
		centro + Vector2(e * 0.62, e * 0.25),
		centro + Vector2(e * 0.42, e * 0.9),
		centro + Vector2(-e * 0.42, e * 0.9),
		centro + Vector2(-e * 0.62, e * 0.25),
	])
	draw_colored_polygon(corpo, Color(cor, 0.22))
	draw_polyline(PackedVector2Array([
		corpo[0], corpo[1], corpo[2], corpo[3], corpo[4], corpo[5], corpo[0],
	]), cor, 2.2, true)
	# Líquido.
	draw_colored_polygon(PackedVector2Array([
		centro + Vector2(-e * 0.5, e * 0.2), centro + Vector2(e * 0.5, e * 0.2),
		centro + Vector2(e * 0.36, e * 0.78), centro + Vector2(-e * 0.36, e * 0.78),
	]), Color(cor, 0.85))
	# Rolha.
	draw_rect(Rect2(centro + Vector2(-e * 0.22, -e * 1.05), Vector2(e * 0.44, e * 0.16)), Color("b98a5a"), true)


func _desenhar_material(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	var pedra := PackedVector2Array([
		centro + Vector2(-e * 0.85, e * 0.35),
		centro + Vector2(-e * 0.55, -e * 0.55),
		centro + Vector2(e * 0.15, -e * 0.8),
		centro + Vector2(e * 0.8, -e * 0.25),
		centro + Vector2(e * 0.7, e * 0.6),
		centro + Vector2(-e * 0.2, e * 0.85),
	])
	draw_colored_polygon(pedra, Color(cor, 0.24))
	draw_polyline(PackedVector2Array([
		pedra[0], pedra[1], pedra[2], pedra[3], pedra[4], pedra[5], pedra[0],
	]), cor, 2.2, true)
	# Veios.
	draw_line(centro + Vector2(-e * 0.5, e * 0.2), centro + Vector2(0.0, -e * 0.1), Color(cor, 0.9), 1.5, true)
	draw_line(centro + Vector2(0.0, -e * 0.1), centro + Vector2(e * 0.45, e * 0.25), Color(cor, 0.9), 1.5, true)


func _desenhar_ferramenta(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	# Cabo.
	draw_line(centro + Vector2(-e * 0.55, e * 0.85), centro + Vector2(e * 0.2, -e * 0.1), Color("b98a5a"), 4.0, true)
	# Cabeça do martelo.
	var cabeca := PackedVector2Array([
		centro + Vector2(-e * 0.15, -e * 0.85),
		centro + Vector2(e * 0.85, -e * 0.55),
		centro + Vector2(e * 0.7, -e * 0.15),
		centro + Vector2(-e * 0.3, -e * 0.45),
	])
	draw_colored_polygon(cabeca, Color(cor, 0.85))
	draw_polyline(PackedVector2Array([cabeca[0], cabeca[1], cabeca[2], cabeca[3], cabeca[0]]), cor, 2.0, true)


func _desenhar_achado(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	var gema := PackedVector2Array([
		centro + Vector2(0.0, -e * 0.95),
		centro + Vector2(e * 0.75, -e * 0.1),
		centro + Vector2(e * 0.35, e * 0.9),
		centro + Vector2(-e * 0.35, e * 0.9),
		centro + Vector2(-e * 0.75, -e * 0.1),
	])
	draw_colored_polygon(gema, Color(cor, 0.3))
	draw_polyline(PackedVector2Array([
		gema[0], gema[1], gema[2], gema[3], gema[4], gema[0],
	]), cor, 2.2, true)
	draw_line(centro + Vector2(0.0, -e * 0.95), centro + Vector2(0.0, e * 0.9), Color(cor, 0.7), 1.2, true)
	draw_line(centro + Vector2(-e * 0.75, -e * 0.1), centro + Vector2(e * 0.75, -e * 0.1), Color(cor, 0.7), 1.2, true)
	draw_circle(centro + Vector2(-e * 0.25, -e * 0.35), 1.8, Color(1.0, 1.0, 1.0, 0.8))


func _desenhar_saco(centro: Vector2, e: float) -> void:
	var cor := _cor_categoria
	draw_circle(centro + Vector2(0.0, e * 0.18), e * 0.72, Color(cor, 0.22))
	draw_arc(centro + Vector2(0.0, e * 0.18), e * 0.72, 0.0, TAU, 24, cor, 2.2, true)
	# Cordão.
	draw_line(centro + Vector2(-e * 0.35, -e * 0.45), centro + Vector2(e * 0.35, -e * 0.45), cor, 2.4, true)
	draw_circle(centro + Vector2(0.0, -e * 0.55), 2.2, cor)
