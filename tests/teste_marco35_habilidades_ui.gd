# Teste do Marco 35: ícones de habilidade/estado e fichas de estado do HUD.
#
# Cobre:
# - os 13 SVGs (7 escolas + 6 estados) existem e rasterizam em runtime;
# - a escola é resolvida a partir do "tipo"/"efeito" da habilidade;
# - cada escola tem textura própria (silhueta distinta, não só cor);
# - a barra de estados monta as fichas certas para bênção, maldição e
#   estados negativos, e se esconde quando não há nada ativo;
# - a linha da árvore de habilidades recebe o ícone da escola.
extends SceneTree

const Icone = preload("res://scripts/icone_habilidade.gd")
const Barra = preload("res://scripts/barra_estados.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	await _run()
	print("RESULTADO: %d falha(s)" % falhas)
	quit(1 if falhas > 0 else 0)


func _run() -> void:
	# 1. Todo tipo e estado tem SVG e carrega.
	for tipo in Icone.TIPOS:
		var textura := Icone.textura_tipo(tipo)
		_verificar(textura != null, "ícone da escola %s carrega" % tipo)
		_verificar(textura != null and textura.get_width() >= 128,
			"ícone de %s é rasterizado em resolução suficiente" % tipo)
	for chave in Icone.ESTADOS:
		_verificar(Icone.textura_estado(chave) != null, "ícone do estado %s carrega" % chave)

	# 2. Escola da habilidade: tipo direto, acento e fallback por efeito.
	_verificar(Icone.tipo_de_habilidade({"tipo": "dano"}) == "dano", "tipo dano resolvido")
	_verificar(Icone.tipo_de_habilidade({"tipo": "específica"}) == "especifica",
		"tipo com acento normalizado")
	_verificar(Icone.tipo_de_habilidade({"efeito": "cura"}) == "cura", "efeito cura vira escola cura")
	_verificar(Icone.tipo_de_habilidade({"efeito": "defesa"}) == "defesa", "efeito defesa vira escola defesa")
	_verificar(Icone.tipo_de_habilidade({}) == "utilidade", "tipo desconhecido cai em utilidade")

	# 3. Silhuetas distintas: texturas de escolas diferentes não são iguais.
	var vistas := {}
	for tipo in Icone.TIPOS:
		var textura := Icone.textura_tipo(tipo)
		var id := textura.get_image().get_data() if textura != null else PackedByteArray()
		_verificar(not id.is_empty(), "escola %s tem imagem própria" % tipo)
		_verificar(not vistas.has(id), "silhueta de %s é distinta das anteriores" % tipo)
		vistas[id] = tipo

	# 4. A barra de estados monta e esconde as fichas corretamente.
	var agora := 1_800_000_000.0
	var barra := Barra.new()
	root.add_child(barra)
	await process_frame
	barra.atualizar({}, agora)
	_verificar(barra.get_child_count() == 0 and not barra.visible,
		"sem estados a barra fica vazia e escondida")

	var personagem := {
		"bencao": {"tipo": "comum", "expira_em": agora + 272.0, "combates_restantes": 3},
		"maldicao_expira_em": agora + 130.0,
		"estados": {"sangramento": true, "envenenado": true, "sono": false},
	}
	barra.atualizar(personagem, agora)
	_verificar(barra.visible, "com estados a barra aparece")
	_verificar(barra.get_child_count() == 4, "quatro fichas: bênção, maldição, sangramento, envenenado")
	var chaves := Barra.chaves_ativas(personagem)
	_verificar(chaves == ["sangramento", "envenenado", "bencao", "maldicao"],
		"ordem das chaves é negativos, bênção e maldição")
	for ficha in barra.get_children():
		var linha := ficha.get_child(0)
		_verificar(linha.get_child_count() == 3, "ficha tem ícone, nome e tempo")
		var imagem: TextureRect = linha.get_child(0)
		_verificar(imagem.texture != null and imagem.visible, "ficha mostra o ícone do estado")

	_verificar(Barra.segundos_restantes(personagem, "bencao", agora) > 270.0,
		"tempo da bênção é lido do save")
	_verificar(Barra.segundos_restantes(personagem, "sangramento", agora) == 0.0,
		"estado sem prazo não mostra contagem")

	barra.atualizar({"estados": {}}, agora)
	_verificar(barra.get_child_count() == 0 and not barra.visible,
		"ao limpar os estados a barra se esconde de novo")
	barra.queue_free()
	await process_frame

	# 5. A árvore de habilidades usa o cabeçalho com ícone.
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var rotulo := Label.new()
	rotulo.text = "Golpe Brutal — Rank 0/10"
	var cabecalho: Control = main.call("_cabecalho_habilidade", {"tipo": "dano"}, rotulo)
	_verificar(cabecalho is HBoxContainer, "cabeçalho da habilidade vira linha com ícone")
	_verificar(cabecalho.get_child_count() == 2, "cabeçalho tem ícone e nome")
	var selo: TextureRect = cabecalho.get_child(0)
	_verificar(selo.texture != null, "cabeçalho carrega o ícone da escola")
	main.queue_free()
	await process_frame
