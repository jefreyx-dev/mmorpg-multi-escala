# Barra de precisão do farm (Marco 13A revisado).
# Centro verde (25% da linha): coleta na hora.
# Áreas amarelas ao redor do centro: 3 acertos parciais para coletar.
# Pontas vermelhas: erro total, com desgaste da ferramenta.
extends Control

const ZONA_ERRO := 0.25
const ZONA_ACERTO := 0.375
const ZONA_COLETA := 0.625

# A escala exibida vai de 1 a 10 (10 é impossível). A barra converte essa
# escala para a velocidade real de deslocamento usando uma referência fixa.
# A base 1.5 deixa a velocidade neutra (escala 8.0) em 4.0, 5x a antiga.
const VELOCIDADE_ESCALA_MAXIMA := 9.99
const VELOCIDADE_ESCALA_REFERENCIA := 3.0
const VELOCIDADE_BARRA_BASE := 1.5

var progresso := 0.0
var direcao := 1.0
var velocidade := VELOCIDADE_BARRA_BASE
var velocidade_escala := 8.0
var ativa := false


func _ready() -> void:
	custom_minimum_size = Vector2(760.0, 118.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func configurar(nova_velocidade: float) -> void:
	velocidade_escala = clampf(nova_velocidade, 1.0, VELOCIDADE_ESCALA_MAXIMA)
	velocidade = VELOCIDADE_BARRA_BASE * velocidade_escala / VELOCIDADE_ESCALA_REFERENCIA
	progresso = 0.0
	direcao = 1.0
	ativa = true
	queue_redraw()


func reiniciar() -> void:
	progresso = 0.0
	direcao = 1.0
	ativa = true
	queue_redraw()


func parar() -> void:
	ativa = false
	queue_redraw()


# Diz em que zona a bolinha parou. Usado pelo main e pelos testes.
func zona(valor: float) -> String:
	if valor >= ZONA_ACERTO and valor <= ZONA_COLETA:
		return "coleta"
	if valor >= ZONA_ERRO and valor <= ZONA_ACERTO:
		return "acerto"
	if valor >= ZONA_COLETA and valor <= 1.0 - ZONA_ERRO:
		return "acerto"
	return "erro"


func _process(delta: float) -> void:
	if not ativa:
		return
	progresso += direcao * velocidade * delta
	if progresso >= 1.0:
		progresso = 1.0
		direcao = -1.0
	elif progresso <= 0.0:
		progresso = 0.0
		direcao = 1.0
	queue_redraw()


func _draw() -> void:
	var margem := 34.0
	var largura := maxf(10.0, size.x - margem * 2.0)
	var y := size.y * 0.50

	# Pontas vermelhas: erro total.
	_desenhar_zona(margem, largura, y, 0.0, ZONA_ERRO, Color("ff5c5c"))
	_desenhar_zona(margem, largura, y, 1.0 - ZONA_ERRO, 1.0, Color("ff5c5c"))
	# Áreas amarelas: acertos parciais.
	_desenhar_zona(margem, largura, y, ZONA_ERRO, ZONA_ACERTO, Color("ffd23f"))
	_desenhar_zona(margem, largura, y, ZONA_COLETA, 1.0 - ZONA_ERRO, Color("ffd23f"))
	# Centro verde: coleta imediata (25% da linha).
	_desenhar_zona(margem, largura, y, ZONA_ACERTO, ZONA_COLETA, Color("6ee06e"))

	draw_line(Vector2(margem, y), Vector2(margem + largura, y), Color("77818c"), 6.0)
	for marco in [0.0, ZONA_ERRO, ZONA_ACERTO, 0.5, ZONA_COLETA, 1.0 - ZONA_ERRO, 1.0]:
		var x := margem + largura * float(marco)
		draw_line(Vector2(x, y - 14.0), Vector2(x, y + 14.0), Color("e8eef5"), 2.0)

	_desenhar_rotulo(margem, largura, y, 0.125, "ERRO", Color("ff8a8a"))
	_desenhar_rotulo(margem, largura, y, 0.3125, "ACERTO", Color("ffd23f"))
	_desenhar_rotulo(margem, largura, y, 0.5, "COLETAR", Color("6ee06e"))
	_desenhar_rotulo(margem, largura, y, 0.6875, "ACERTO", Color("ffd23f"))
	_desenhar_rotulo(margem, largura, y, 0.875, "ERRO", Color("ff8a8a"))

	var x_bolinha := margem + largura * progresso
	draw_circle(Vector2(x_bolinha, y + 2.0), 14.0, Color(0.0, 0.0, 0.0, 0.25))
	draw_circle(Vector2(x_bolinha, y), 12.0, Color.WHITE)
	draw_arc(Vector2(x_bolinha, y), 14.0, 0.0, TAU, 24, Color(0.1, 0.1, 0.1, 0.45), 2.0)


func _desenhar_zona(margem: float, largura: float, y: float, inicio: float, fim: float, cor: Color) -> void:
	var x0 := margem + largura * inicio
	var x1 := margem + largura * fim
	draw_rect(Rect2(x0, y - 16.0, x1 - x0, 32.0), Color(cor.r, cor.g, cor.b, 0.25))
	draw_rect(Rect2(x0, y - 16.0, x1 - x0, 32.0), Color(cor.r, cor.g, cor.b, 0.55), false, 2.0)


func _desenhar_rotulo(margem: float, largura: float, y: float, posicao: float, texto: String, cor: Color) -> void:
	var x := margem + largura * posicao
	var deslocamento := -22.0
	if texto == "ERRO" and posicao < 0.5:
		deslocamento = 0.0
	elif texto == "ERRO":
		deslocamento = -44.0
	elif texto == "ACERTO" and posicao < 0.5:
		deslocamento = -26.0
	elif texto == "ACERTO":
		deslocamento = -30.0
	elif texto == "COLETAR":
		deslocamento = -34.0
	draw_string(
		ThemeDB.fallback_font, Vector2(x + deslocamento, y + 38.0),
		texto, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, cor
	)
