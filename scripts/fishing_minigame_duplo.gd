# Minigame duplo da pesca: duas barras de precisão.
# Barra de cima "PEIXE": a bolinha vai de um lado para o outro sozinha,
# na velocidade do peixe (peixe pequeno = devagar, raro = rápido).
# Barra de baixo "PUXADA": a bolinha vai para a ponta sozinha. O jogador
# aperta ESPAÇO repetido (não é segurar) para fazer força e empurrar a
# bolinha de volta para o centro.
#
# REGRA DA FUGA (confirmada pelo Jeferson): no início a bolinha da puxada
# vai para a ponta DEVAGAR e depois acelera com o tempo de luta. Se ela
# chegar ao fim (1.0), o peixe escapa e não há saque. A deriva em cada
# instante é lerp(deriva_inicial, deriva_final, tempo_luta / tempo_deriva_maxima).
#
# CAPTURA: quando as DUAS bolinhas estão na zona verde do meio ao mesmo
# tempo, o progresso de captura enche. Fora do meio, ele cai devagar.
# Quando o progresso chega a 1.0, o peixe é pescado.
#
# Segue o padrão de FarmMinigameBar (Control, _draw, sem sinais: o main.gd
# lê o estado por polling). O main.gd é quem recebe o ESPAÇO e chama
# puxar(); esta barra não trata input sozinha, para não duplicar o input
# que o main.gd já intercepta.
extends Control

# Limite das pontas vermelhas (igual ao da barra de coleta).
const LIMITE_ERRO := 0.25

# Valores padrão; configurar() substitui pelos do peixe sorteado.
const DERIVA_INICIAL_PADRAO := 0.05
const DERIVA_FINAL_PADRAO := 0.24
const TEMPO_DERIVA_MAXIMA_PADRAO := 8.0
const IMPULSO_TOQUE_PADRAO := 0.085
const PUXADA_MINIMA_PADRAO := 0.15
const DECAIMENTO_CAPTURA_PADRAO := 0.05

var ativa := false
# "parada", "luta", "capturado" ou "escapou". O main.gd lê com estado().
var _estado := "parada"

var peixe_pos := 0.5
var peixe_direcao := 1.0
var peixe_velocidade := 0.55
var puxada_pos := 0.5
var tempo_luta := 0.0
var progresso_captura := 0.0
var tempo_captura_necessario := 1.5
var meia_faixa_central := 0.125
var deriva_inicial := DERIVA_INICIAL_PADRAO
var deriva_final := DERIVA_FINAL_PADRAO
var tempo_deriva_maxima := TEMPO_DERIVA_MAXIMA_PADRAO
var impulso_toque := IMPULSO_TOQUE_PADRAO
var puxada_minima := PUXADA_MINIMA_PADRAO
var decaimento_captura := DECAIMENTO_CAPTURA_PADRAO
# Só para o desenho piscar a barra de puxada logo depois de um toque.
var _tempo_desde_toque := 99.0


func _ready() -> void:
	custom_minimum_size = Vector2(760.0, 300.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# Começa a luta com os parâmetros do peixe (ver FishingSystem.parametros_luta).
func configurar(parametros: Dictionary) -> void:
	peixe_velocidade = float(parametros.get("velocidade_peixe", 0.55))
	tempo_captura_necessario = maxf(0.5, float(parametros.get("tempo_captura", 1.5)))
	meia_faixa_central = clampf(float(parametros.get("meia_faixa_central", 0.125)), 0.05, 0.25)
	deriva_inicial = float(parametros.get("deriva_inicial", DERIVA_INICIAL_PADRAO))
	deriva_final = float(parametros.get("deriva_final", DERIVA_FINAL_PADRAO))
	tempo_deriva_maxima = maxf(0.5, float(parametros.get("tempo_deriva_maxima", TEMPO_DERIVA_MAXIMA_PADRAO)))
	impulso_toque = float(parametros.get("impulso_toque", IMPULSO_TOQUE_PADRAO))
	puxada_minima = float(parametros.get("puxada_minima", PUXADA_MINIMA_PADRAO))
	decaimento_captura = float(parametros.get("decaimento_captura", DECAIMENTO_CAPTURA_PADRAO))
	peixe_pos = 0.5
	peixe_direcao = 1.0 if randf() < 0.5 else -1.0
	puxada_pos = 0.5
	tempo_luta = 0.0
	progresso_captura = 0.0
	_tempo_desde_toque = 99.0
	_estado = "luta"
	ativa = true
	queue_redraw()


func parar() -> void:
	ativa = false
	_estado = "parada"
	queue_redraw()


func estado() -> String:
	return _estado


func escapou() -> bool:
	return _estado == "escapou"


func capturado() -> bool:
	return _estado == "capturado"


func progresso() -> float:
	return progresso_captura


# Deriva da bolinha da puxada neste instante da luta. Começa lenta e
# acelera até deriva_final quando tempo_luta chega a tempo_deriva_maxima.
func deriva_atual() -> float:
	var t := clampf(tempo_luta / maxf(0.01, tempo_deriva_maxima), 0.0, 1.0)
	return lerpf(deriva_inicial, deriva_final, t)


func centro_inicio() -> float:
	return 0.5 - meia_faixa_central


func centro_fim() -> float:
	return 0.5 + meia_faixa_central


func esta_no_centro(valor: float) -> bool:
	return valor >= centro_inicio() and valor <= centro_fim()


func peixe_no_centro() -> bool:
	return esta_no_centro(peixe_pos)


func puxada_no_centro() -> bool:
	return esta_no_centro(puxada_pos)


func alinhado() -> bool:
	return peixe_no_centro() and puxada_no_centro()


# Um toque no Espaço: empurra a bolinha da puxada de volta para o centro.
# Nunca passa de puxada_minima, para apertar demais não jogar a bolinha
# para a outra ponta. Fora da luta, o toque não faz nada.
func puxar() -> void:
	if not ativa or _estado != "luta":
		return
	puxada_pos = maxf(puxada_minima, puxada_pos - impulso_toque)
	_tempo_desde_toque = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if not ativa or _estado != "luta":
		return
	tempo_luta += delta
	_tempo_desde_toque += delta

	# Peixe: vai e volta sozinho, na velocidade dele.
	peixe_pos += peixe_direcao * peixe_velocidade * delta
	if peixe_pos >= 1.0:
		peixe_pos = 1.0
		peixe_direcao = -1.0
	elif peixe_pos <= 0.0:
		peixe_pos = 0.0
		peixe_direcao = 1.0

	# Puxada: deriva para a ponta (1.0), cada vez mais rápido. É a regra
	# da fuga: no início dá tempo de reagir, depois o peixe puxa forte.
	puxada_pos += deriva_atual() * delta
	if puxada_pos >= 1.0:
		puxada_pos = 1.0
		_estado = "escapou"
		ativa = false
		queue_redraw()
		return

	# Captura: as duas no centro ao mesmo tempo enchem o progresso;
	# fora do centro, o progresso cai devagar.
	if alinhado():
		progresso_captura += delta / maxf(0.01, tempo_captura_necessario)
	else:
		progresso_captura -= decaimento_captura * delta
	progresso_captura = clampf(progresso_captura, 0.0, 1.0)
	if progresso_captura >= 1.0:
		_estado = "capturado"
		ativa = false
	queue_redraw()


# Ajuda para testes: avança a luta em passos de 0.05 s, com um número de
# toques distribuídos no período. Não usar durante o jogo de verdade.
func avancar(segundos: float, toques: int = 0) -> void:
	var passos := maxi(1, int(segundos / 0.05))
	var intervalo_toque := passos / maxi(1, toques) if toques > 0 else 0
	for i in passos:
		if toques > 0 and intervalo_toque > 0 and i % intervalo_toque == 0:
			puxar()
		_process(0.05)
		if _estado != "luta":
			break


func _draw() -> void:
	var margem := 34.0
	var largura := maxf(10.0, size.x - margem * 2.0)

	_desenhar_barra(margem, largura, 62.0, peixe_pos, "PEIXE", Color("6ec8ff"))
	_desenhar_barra(margem, largura, 162.0, puxada_pos, "PUXADA  —  aperte ESPAÇO", Color("ffd23f"))

	# Barra de progresso da captura, embaixo.
	var y_progresso := 248.0
	draw_string(ThemeDB.fallback_font, Vector2(margem, y_progresso - 12.0), "CAPTURA", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color("e8eef5"))
	draw_rect(Rect2(margem, y_progresso, largura, 18.0), Color(0.0, 0.0, 0.0, 0.35))
	draw_rect(Rect2(margem, y_progresso, largura * progresso_captura, 18.0), Color("6ee06e"))
	draw_rect(Rect2(margem, y_progresso, largura, 18.0), Color("e8eef5"), false, 2.0)
	var texto_progresso := "%.0f%%" % (progresso_captura * 100.0)
	draw_string(ThemeDB.fallback_font, Vector2(margem + largura * 0.5 - 16.0, y_progresso + 15.0), texto_progresso, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color.WHITE)

	if _estado == "escapou":
		draw_string(ThemeDB.fallback_font, Vector2(margem, 292.0), "O peixe escapou! A linha foi até a ponta.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("ff8a8a"))
	elif _estado == "capturado":
		draw_string(ThemeDB.fallback_font, Vector2(margem, 292.0), "Pescou! As duas barras ficaram no centro.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("6ee06e"))


func _desenhar_barra(margem: float, largura: float, y: float, posicao: float, titulo: String, cor_bolinha: Color) -> void:
	var inicio_centro := centro_inicio()
	var fim_centro := centro_fim()
	draw_string(ThemeDB.fallback_font, Vector2(margem, y - 28.0), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("e8eef5"))

	# Pontas vermelhas: perigo (na puxada, a ponta direita é a fuga).
	_desenhar_zona(margem, largura, y, 0.0, LIMITE_ERRO, Color("ff5c5c"))
	_desenhar_zona(margem, largura, y, 1.0 - LIMITE_ERRO, 1.0, Color("ff5c5c"))
	# Áreas amarelas: perto do centro, mas ainda sem capturar.
	_desenhar_zona(margem, largura, y, LIMITE_ERRO, inicio_centro, Color("ffd23f"))
	_desenhar_zona(margem, largura, y, fim_centro, 1.0 - LIMITE_ERRO, Color("ffd23f"))
	# Centro verde: é aqui que as duas barras precisam estar juntas.
	_desenhar_zona(margem, largura, y, inicio_centro, fim_centro, Color("6ee06e"))

	draw_line(Vector2(margem, y), Vector2(margem + largura, y), Color("77818c"), 6.0)
	for marco in [0.0, LIMITE_ERRO, inicio_centro, 0.5, fim_centro, 1.0 - LIMITE_ERRO, 1.0]:
		var x := margem + largura * float(marco)
		draw_line(Vector2(x, y - 14.0), Vector2(x, y + 14.0), Color("e8eef5"), 2.0)

	# A bolinha pisca logo depois de um toque na barra de puxada.
	var cor := cor_bolinha
	if titulo.begins_with("PUXADA") and _tempo_desde_toque < 0.12:
		cor = Color.WHITE
	var x_bolinha := margem + largura * clampf(posicao, 0.0, 1.0)
	draw_circle(Vector2(x_bolinha, y + 2.0), 14.0, Color(0.0, 0.0, 0.0, 0.25))
	draw_circle(Vector2(x_bolinha, y), 12.0, cor)
	draw_arc(Vector2(x_bolinha, y), 14.0, 0.0, TAU, 24, Color(0.1, 0.1, 0.1, 0.45), 2.0)


func _desenhar_zona(margem: float, largura: float, y: float, inicio: float, fim: float, cor: Color) -> void:
	if fim <= inicio:
		return
	var x0 := margem + largura * inicio
	var x1 := margem + largura * fim
	draw_rect(Rect2(x0, y - 16.0, x1 - x0, 32.0), Color(cor.r, cor.g, cor.b, 0.25))
	draw_rect(Rect2(x0, y - 16.0, x1 - x0, 32.0), Color(cor.r, cor.g, cor.b, 0.55), false, 2.0)
