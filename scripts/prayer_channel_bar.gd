# Barra da canalização da prece.
# A bolinha sobe e desce sozinha enquanto o botão está segurado. Soltar
# dentro da zona verde conclui a prece; soltar fora falha. Segue o padrão
# de FarmMinigameBar (Control, _draw, sem sinais: o main.gd lê por polling,
# mas aqui o input de segurar/soltar é tratado pelo main.gd).
extends Control

var ativa := false
var posicao := 0.0
var direcao := 1.0
var velocidade := 0.80
var zona_inicio := 0.42
var zona_fim := 0.62
var _resultado := ""


func _ready() -> void:
	custom_minimum_size = Vector2(760.0, 150.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func configurar(parametros: Dictionary) -> void:
	velocidade = maxf(0.20, float(parametros.get("velocidade", 0.80)))
	zona_inicio = clampf(float(parametros.get("zona_inicio", 0.42)), 0.0, 0.95)
	zona_fim = clampf(float(parametros.get("zona_fim", 0.62)), zona_inicio + 0.01, 1.0)
	posicao = 0.0
	direcao = 1.0
	_resultado = ""
	ativa = false
	queue_redraw()


func iniciar() -> void:
	posicao = 0.0
	direcao = 1.0
	_resultado = ""
	ativa = true
	queue_redraw()


func parar() -> void:
	ativa = false
	queue_redraw()


# Solta o botão e devolve "verde" ou "fora".
func soltar() -> String:
	if not ativa:
		return _resultado if not _resultado.is_empty() else "fora"
	ativa = false
	_resultado = "verde" if na_zona_verde() else "fora"
	queue_redraw()
	return _resultado


func na_zona_verde() -> bool:
	return posicao >= zona_inicio and posicao <= zona_fim


func resultado() -> String:
	return _resultado


# Ajuda para os testes: força uma posição sem esperar o _process.
func definir_posicao(valor: float) -> void:
	posicao = clampf(valor, 0.0, 1.0)
	queue_redraw()


# Ajuda para os testes: avança a oscilação em passos pequenos.
func avancar(segundos: float, passos: int = 20) -> void:
	var total := maxi(1, passos)
	for i in total:
		_process(segundos / float(total))


func _process(delta: float) -> void:
	if not ativa:
		return
	posicao += direcao * velocidade * delta
	if posicao >= 1.0:
		posicao = 1.0
		direcao = -1.0
	elif posicao <= 0.0:
		posicao = 0.0
		direcao = 1.0
	queue_redraw()


func _draw() -> void:
	var margem := 34.0
	var largura := maxf(10.0, size.x - margem * 2.0)
	var y := 70.0

	draw_string(ThemeDB.fallback_font, Vector2(margem, y - 34.0),
		"Canalização — segure e solte no verde", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("e8eef5"))

	# Pontas vermelhas e zona verde.
	draw_rect(Rect2(margem, y - 17.0, largura, 34.0), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(Rect2(margem, y - 17.0, largura * zona_inicio, 34.0), Color(1.0, 0.35, 0.35, 0.30))
	draw_rect(Rect2(margem + largura * zona_fim, y - 17.0, largura * (1.0 - zona_fim), 34.0), Color(1.0, 0.35, 0.35, 0.30))
	draw_rect(Rect2(margem + largura * zona_inicio, y - 17.0, largura * (zona_fim - zona_inicio), 34.0),
		Color(0.35, 1.0, 0.45, 0.38))
	draw_rect(Rect2(margem + largura * zona_inicio, y - 17.0, largura * (zona_fim - zona_inicio), 34.0),
		Color(0.35, 1.0, 0.45, 0.75), false, 2.0)
	draw_rect(Rect2(margem, y - 17.0, largura, 34.0), Color("e8eef5"), false, 2.0)

	for marco in [zona_inicio, 0.5, zona_fim]:
		var x := margem + largura * float(marco)
		draw_line(Vector2(x, y - 20.0), Vector2(x, y + 20.0), Color("e8eef5"), 2.0)

	var x_bolinha := margem + largura * clampf(posicao, 0.0, 1.0)
	draw_circle(Vector2(x_bolinha, y + 2.0), 14.0, Color(0.0, 0.0, 0.0, 0.25))
	draw_circle(Vector2(x_bolinha, y), 12.0, Color("ffd23f"))
	draw_arc(Vector2(x_bolinha, y), 14.0, 0.0, TAU, 24, Color(0.1, 0.1, 0.1, 0.45), 2.0)

	if _resultado == "verde":
		draw_string(ThemeDB.fallback_font, Vector2(margem, 125.0),
			"Prece concluída!", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("6ee06e"))
	elif _resultado == "fora":
		draw_string(ThemeDB.fallback_font, Vector2(margem, 125.0),
			"Fora do verde: a canalização falhou.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("ff8a8a"))
