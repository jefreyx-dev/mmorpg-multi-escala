# Barra de precisão do farm (Marco 13A revisado).
# Cinco pontos: erro total nas pontas, +2 tentativas nos pontos vizinhos
# e coleta no centro. A bolinha branca percorre a linha até o jogador parar.
extends Control

const MARCOS: Array[float] = [0.0, 0.25, 0.5, 0.75, 1.0]
const ROTULOS: Array[String] = ["ERRO", "+2", "COLETAR", "+2", "ERRO"]
const CORES: Array[Color] = [
	Color("ff5c5c"), Color("ffd23f"), Color("6ee06e"), Color("ffd23f"), Color("ff5c5c")
]

var progresso := 0.0
var direcao := 1.0
var velocidade := 0.5
var faixa_acerto := 0.075
var ativa := false


func _ready() -> void:
	custom_minimum_size = Vector2(760.0, 112.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func configurar(nova_velocidade: float, nova_faixa: float) -> void:
	velocidade = clampf(nova_velocidade, 0.15, 2.0)
	faixa_acerto = clampf(nova_faixa, 0.035, 0.14)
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
	var faixa_px := largura * faixa_acerto

	# Zonas coloridas: vermelho nas pontas, amarelo nos pontos +2 e verde no centro.
	for i in MARCOS.size():
		var centro := margem + largura * float(MARCOS[i])
		var largura_zona := faixa_px * (1.0 if i == 0 or i == 4 else 2.0)
		var inicio := centro - largura_zona * 0.5
		if i == 0:
			inicio = margem
		elif i == 4:
			inicio = margem + largura - largura_zona
		draw_rect(
			Rect2(inicio, y - 15.0, largura_zona, 30.0),
			Color(CORES[i].r, CORES[i].g, CORES[i].b, 0.22)
		)

	draw_line(Vector2(margem, y), Vector2(margem + largura, y), Color("77818c"), 6.0)
	for i in MARCOS.size():
		var x := margem + largura * float(MARCOS[i])
		draw_circle(Vector2(x, y), 9.0, CORES[i])
		var deslocamento := -22.0
		if i == 0:
			deslocamento = 0.0
		elif i == 4:
			deslocamento = -48.0
		draw_string(
			ThemeDB.fallback_font, Vector2(x + deslocamento, y + 34.0),
			ROTULOS[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, CORES[i]
		)

	var x_bolinha := margem + largura * progresso
	draw_circle(Vector2(x_bolinha, y + 2.0), 14.0, Color(0.0, 0.0, 0.0, 0.25))
	draw_circle(Vector2(x_bolinha, y), 12.0, Color.WHITE)
	draw_arc(Vector2(x_bolinha, y), 14.0, 0.0, TAU, 24, Color(0.1, 0.1, 0.1, 0.45), 2.0)
