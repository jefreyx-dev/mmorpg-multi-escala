extends Control

# Tela de criação: os dados das raças são carregados de data/racas.json.
const ARQUIVO_RACAS := "res://data/racas.json"
const CENA_JOGO := "res://scenes/Main.tscn"
const SaveSystem = preload("res://scripts/save_system.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")
const SistemaInventario = preload("res://scripts/inventory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")

var racas: Array[Dictionary] = []
var indice_raca := 0
var campo_nome: LineEdit
var seletor_raca: OptionButton
var seletor_genero: OptionButton
var texto_descricao: Label
var texto_atributos: Label
var texto_inata: Label
var texto_aviso: Label
var botao_continuar: Button
var dialogo_substituir: ConfirmationDialog


func _ready() -> void:
	if not _carregar_racas():
		return
	_criar_interface()
	_atualizar_detalhes()
	_atualizar_botao_continuar()


func _carregar_racas() -> bool:
	var arquivo := FileAccess.open(ARQUIVO_RACAS, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir res://data/racas.json")
		return false

	var resultado: Variant = JSON.parse_string(arquivo.get_as_text())
	if not resultado is Dictionary or not resultado.has("racas"):
		push_error("O arquivo racas.json está inválido ou não contém a lista 'racas'.")
		return false

	for dado in resultado["racas"]:
		if dado is Dictionary:
			racas.append(dado)
	if racas.is_empty():
		push_error("Nenhuma raça foi encontrada em racas.json.")
		return false
	return true


func _criar_interface() -> void:
	# Fundo e painel são criados por código para não exigir assets externos.
	var fundo := ColorRect.new()
	fundo.color = Color("17232b")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(620, 560)
	centro.add_child(painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 12)
	painel.add_child(coluna)

	var titulo := Label.new()
	titulo.text = "Criar personagem"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 30)
	coluna.add_child(titulo)

	_adicionar_rotulo(coluna, "Nome do personagem")
	campo_nome = LineEdit.new()
	campo_nome.placeholder_text = "Digite um nome"
	campo_nome.max_length = 24
	coluna.add_child(campo_nome)

	_adicionar_rotulo(coluna, "Raça")
	seletor_raca = OptionButton.new()
	for raca in racas:
		seletor_raca.add_item(str(raca.get("nome", "Raça sem nome")))
		seletor_raca.set_item_metadata(seletor_raca.item_count - 1, raca.get("id", ""))
	seletor_raca.item_selected.connect(_ao_selecionar_raca)
	coluna.add_child(seletor_raca)

	_adicionar_rotulo(coluna, "Gênero")
	seletor_genero = OptionButton.new()
	coluna.add_child(seletor_genero)

	texto_descricao = Label.new()
	texto_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_descricao)

	texto_inata = Label.new()
	texto_inata.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_inata)

	texto_atributos = Label.new()
	texto_atributos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(texto_atributos)

	texto_aviso = Label.new()
	texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coluna.add_child(texto_aviso)

	var linha_acoes := HBoxContainer.new()
	linha_acoes.add_theme_constant_override("separation", 10)
	coluna.add_child(linha_acoes)

	botao_continuar = Button.new()
	botao_continuar.text = "Continuar jogo salvo"
	botao_continuar.custom_minimum_size.y = 44
	botao_continuar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_continuar.pressed.connect(_continuar_jogo)
	linha_acoes.add_child(botao_continuar)

	var botao_novo := Button.new()
	botao_novo.text = "Criar novo personagem"
	botao_novo.custom_minimum_size.y = 44
	botao_novo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao_novo.pressed.connect(_ao_iniciar_novo_personagem)
	linha_acoes.add_child(botao_novo)

	dialogo_substituir = ConfirmationDialog.new()
	dialogo_substituir.dialog_text = "Já existe um personagem salvo. Criar outro vai substituir esse salvamento. Continuar?"
	dialogo_substituir.get_ok_button().text = "Substituir salvamento"
	dialogo_substituir.confirmed.connect(_criar_personagem)
	add_child(dialogo_substituir)


func _adicionar_rotulo(pai: VBoxContainer, texto: String) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", 16)
	pai.add_child(rotulo)


func _ao_selecionar_raca(novo_indice: int) -> void:
	indice_raca = novo_indice
	_atualizar_detalhes()


func _ao_iniciar_novo_personagem() -> void:
	if SaveSystem.existe_save():
		dialogo_substituir.popup_centered()
	else:
		_criar_personagem()


func _continuar_jogo() -> void:
	var personagem := SaveSystem.carregar()
	if personagem.is_empty():
		texto_aviso.text = "O salvamento não pôde ser carregado. Crie um novo personagem ou confira o arquivo de save."
		botao_continuar.visible = false
		return
	call_deferred("_abrir_mundo")


func _atualizar_botao_continuar() -> void:
	var personagem := SaveSystem.carregar()
	botao_continuar.visible = not personagem.is_empty()
	if not personagem.is_empty():
		botao_continuar.text = "Continuar: %s — nível %d" % [
			str(personagem.get("nome", "Personagem")), int(personagem.get("nivel", 1))
		]


func _atualizar_detalhes() -> void:
	if racas.is_empty():
		return
	indice_raca = clampi(indice_raca, 0, racas.size() - 1)
	var raca: Dictionary = racas[indice_raca]
	texto_descricao.text = str(raca.get("descricao", ""))
	texto_inata.text = "Habilidade inata: %s\n%s" % [
		str(raca.get("habilidade_inata", "—")),
		SistemaRacas.efeito_texto(str(raca.get("id", "")))
	]

	var atributos: Dictionary = raca.get("atributos", {})
	var multiplicadores: Dictionary = raca.get("multiplicadores", {})
	var linhas: PackedStringArray = ["Atributos iniciais (multiplicador por ponto):"]
	for chave in ["forca", "destreza", "inteligencia", "vitalidade", "sabedoria", "carisma"]:
		var nome := str(chave).capitalize()
		var valor := int(atributos.get(chave, 0))
		var mult := float(multiplicadores.get(chave, 1.0))
		linhas.append("%s: %d (×%.2f)" % [nome, valor, mult])
	texto_atributos.text = "   |   ".join(linhas.slice(1))

	seletor_genero.clear()
	var generos: Array = raca.get("generos", ["Masculino", "Feminino"])
	for genero in generos:
		seletor_genero.add_item(str(genero))
	seletor_genero.select(0)
	texto_aviso.text = "Gênero permitido para esta raça: %s" % ", ".join(PackedStringArray(generos))


func _criar_personagem() -> void:
	var nome := campo_nome.text.strip_edges()
	if nome.is_empty():
		texto_aviso.text = "Digite um nome para o personagem."
		return
	if seletor_genero.item_count == 0:
		texto_aviso.text = "Esta raça não possui gênero configurado no JSON."
		return

	var raca: Dictionary = racas[indice_raca]
	var personagem := {
		"nome": nome,
		"raca_id": raca.get("id", ""),
		"raca": raca.get("nome", ""),
		"genero": seletor_genero.get_item_text(seletor_genero.selected),
		"atributos": raca.get("atributos", {}).duplicate(true),
		# Guarda a base racial para a ficha (e para migrações) saber quanto já foi gasto.
		"atributos_base": raca.get("atributos", {}).duplicate(true),
		"multiplicadores": raca.get("multiplicadores", {}).duplicate(true),
		"marco10_migrado": true,
		"habilidade_inata": raca.get("habilidade_inata", ""),
		"nivel": 1,
		"xp_atual": 0,
		"xp_total": 0,
		"pontos_atributo": 0,
		"pontos_habilidade": 0,
		"ranks_habilidade": {},
		"classe_id": "",
		"inventario": {}
	}

	# Cada raça começa com a ferramenta da sua profissão já equipada.
	var catalogo := SistemaInventario.carregar_catalogo()
	Equipamento.garantir_ferramenta_inicial(personagem, catalogo)

	if not SaveSystem.salvar(personagem):
		texto_aviso.text = "Não foi possível salvar o personagem."
		return
	call_deferred("_abrir_mundo")


func _abrir_mundo() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(CENA_JOGO)
