# Teste dos Marcos 32-37: equipamento visível, conjuntos, baús, acessibilidade
# e codex. Cobre sistemas puros, integração no jogador/HUD e persistência.
extends SceneTree

const SaveSystem = preload("res://scripts/save_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const Equipamento = preload("res://scripts/equipment_system.gd")
const EquipVisual = preload("res://scripts/equipment_visual.gd")
const Conjuntos = preload("res://scripts/set_bonus_system.gd")
const Armazenamento = preload("res://scripts/storage_system.gd")
const Codex = preload("res://scripts/codex_system.gd")
const Localizacao = preload("res://scripts/localization_system.gd")
const Animado = preload("res://scripts/animated_character.gd")
const Progressao = preload("res://scripts/character_progression.gd")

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


func _limpar_save() -> void:
	var caminho := "user://personagem.json"
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))
	var backup := "user://personagem.bak"
	if FileAccess.file_exists(backup):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup))


func _personagem() -> Dictionary:
	return {
		"nome": "Aurora", "raca_id": "elfos", "raca": "elfos", "genero": "Feminino",
		"atributos": {
			"forca": 30.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 30.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"atributos_base": {
			"forca": 30.0, "destreza": 40.0, "inteligencia": 30.0,
			"vitalidade": 30.0, "sabedoria": 25.0, "carisma": 20.0,
		},
		"nivel": 100, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [],
		"inventario": {
			"espada_ferro": 1, "armadura_couro": 1, "anel_ferro": 1,
			"machado_runico": 1, "madeira_bruta": 5, "pocao_menor": 2,
		},
		"equipamento": {"arma": "", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {},
		"ouro": 5000, "gloria": 100, "marco10_migrado": true,
		"planeta": {"id": "planeta_vale", "nome": "Vale de Aether", "seed": 20261204},
	}


func _run() -> void:
	_limpar_save()
	await _testar_equipamento_visual()
	_testar_conjuntos()
	_testar_armazenamento()
	_testar_acessibilidade()
	await _testar_codex()
	await _testar_paineis()
	await _testar_combate_equipamento()
	_limpar_save()


func _testar_equipamento_visual() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var heroi := _personagem()
	heroi["equipamento"] = {"arma": "espada_ferro", "armadura": "armadura_couro", "acessorio": "anel_ferro"}
	var visual := Animado.new()
	root.add_child(visual)
	var carregou: bool = visual.configurar_raca("elfos", "Feminino", 1.0)
	await process_frame
	_verificar(carregou, "o modelo base carrega para o equipamento visível")
	var resumo := EquipVisual.aplicar(visual, heroi, catalogo)
	_verificar(str(resumo.get("arma", "")) == "espada", "espada equipada vira lâmina visível")
	_verificar(bool(resumo.get("armadura", false)), "armadura equipada vira ombreiras visíveis")
	_verificar(bool(resumo.get("acessorio", false)), "acessório equipado vira anel na mão")
	var pecas_espada := EquipVisual.contar_pecas(visual)
	_verificar(pecas_espada >= 3, "o modelo recebe as peças presas ao esqueleto (%d)" % pecas_espada)
	# As peças devem usar o mesmo cel-shading do corpo (ShaderMaterial com
	# contorno em next_pass), não StandardMaterial3D. As malhas ficam dentro
	# dos suportes "EquipVisual_*", então procuramos os descendentes deles.
	var todas_cel := true
	var total_malhas := 0
	for malha_no in visual.find_children("*", "MeshInstance3D", true, false):
		var dentro := false
		var atual := malha_no.get_parent()
		while atual != null:
			if str(atual.name).begins_with(EquipVisual.PREFIXO):
				dentro = true
				break
			atual = atual.get_parent()
		if not dentro:
			continue
		total_malhas += 1
		var material := (malha_no as MeshInstance3D).material_override
		if not (material is ShaderMaterial) or (material as ShaderMaterial).next_pass == null:
			todas_cel = false
	_verificar(total_malhas > 0 and todas_cel,
		"as peças de equipamento usam material cel com contorno")
	heroi["equipamento"]["arma"] = "machado_runico"
	var resumo_machado := EquipVisual.aplicar(visual, heroi, catalogo)
	_verificar(str(resumo_machado.get("arma", "")) == "machado", "trocar para machado muda o tipo visual")
	_verificar(EquipVisual.contar_pecas(visual) == 4,
		"trocar de arma remove as peças antigas e adiciona o selo sem duplicar")
	visual.queue_free()
	await process_frame


func _testar_conjuntos() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var dados := Conjuntos.carregar_dados()
	var heroi := _personagem()
	heroi["equipamento"] = {"arma": "espada_ferro", "armadura": "armadura_couro", "acessorio": ""}
	var ativos := Conjuntos.ativos(heroi, catalogo, dados)
	var sentinela := {}
	for conjunto in ativos:
		if str(conjunto.get("id", "")) == "sentinela_ferro":
			sentinela = conjunto
	_verificar(int(sentinela.get("contagem", 0)) == 2, "duas peças ativam o conjunto Sentinela")
	var bonus := Conjuntos.bonus_total(heroi, catalogo, dados)
	_verificar(is_equal_approx(float(bonus.get("defesa", 0.0)), 2.0),
		"duas peças dão +2 de defesa")
	heroi["equipamento"]["acessorio"] = "anel_ferro"
	var bonus_tres := Conjuntos.bonus_total(heroi, catalogo, dados)
	_verificar(is_equal_approx(float(bonus_tres.get("dano_corpo", 0.0)), 2.0),
		"três peças ativam o segundo bônus de dano")
	_verificar(is_equal_approx(float(bonus_tres.get("vida_max", 0.0)), 15.0),
		"três peças ativam o bônus de vida")
	var texto := Conjuntos.texto_painel(heroi, catalogo, dados)
	_verificar(texto.contains("Sentinela de Ferro"), "o painel lista o conjunto ativo")
	_verificar(texto.contains("Total dos conjuntos"), "o painel soma os bônus ativos")
	# Integração real: os bônus de conjunto entram nos atributos derivados.
	var sem_equipamento := _personagem()
	sem_equipamento["equipamento"] = {"arma": "", "armadura": "", "acessorio": ""}
	var base := Progressao.calcular_derivados(sem_equipamento)
	var com_conjunto := Progressao.calcular_derivados(heroi)
	# O esperado é a soma das peças + os bônus de conjunto, provando que o
	# calcular_derivados não ignora o Marco 33.
	var pecas := Equipamento.bonus_total(heroi, catalogo)
	var conjunto := Conjuntos.bonus_total(heroi, catalogo, dados)
	var vitalidade_pecas := float((pecas["atributos"] as Dictionary).get("vitalidade", 0.0))
	var defesa_esperada := float(pecas["defesa"]) + vitalidade_pecas * 1.5 + float(conjunto.get("defesa", 0.0))
	var dano_esperado := float(pecas["dano_corpo"]) + float(conjunto.get("dano_corpo", 0.0))
	var vida_esperada := vitalidade_pecas * 10.0 + float(conjunto.get("vida_max", 0.0))
	_verificar(is_equal_approx(float(com_conjunto["defesa"]) - float(base["defesa"]), defesa_esperada),
		"o conjunto soma defesa além das peças")
	_verificar(is_equal_approx(float(conjunto.get("defesa", 0.0)), 2.0),
		"o conjunto ativo realmente vale +2 de defesa")
	_verificar(is_equal_approx(float(com_conjunto["dano_corpo_a_corpo"]) - float(base["dano_corpo_a_corpo"]), dano_esperado),
		"o conjunto soma dano além da espada")
	_verificar(is_equal_approx(float(com_conjunto["vida_maxima"]) - float(base["vida_maxima"]), vida_esperada),
		"o conjunto soma vida além do anel")


func _testar_armazenamento() -> void:
	var catalogo := Inventario.carregar_catalogo()
	var dados := Armazenamento.carregar_dados()
	var heroi := _personagem()
	Armazenamento.normalizar_personagem(heroi, dados)
	var guardar := Armazenamento.guardar(heroi, "base", "espada_ferro", 1, catalogo, dados)
	_verificar(bool(guardar.get("ok", false)), "guardar item no baú funciona")
	_verificar(int(heroi["inventario"].get("espada_ferro", 0)) == 0,
		"o item guardado sai da mochila")
	_verificar(int(Armazenamento.itens_bau(heroi, "base").get("espada_ferro", 0)) == 1,
		"o item aparece no baú sem duplicar")
	var repetido := Armazenamento.guardar(heroi, "base", "espada_ferro", 1, catalogo, dados)
	_verificar(not bool(repetido.get("ok", false)), "não dá para guardar item que não está na mochila")
	var retirar := Armazenamento.retirar(heroi, "base", "espada_ferro", 1, catalogo, dados)
	_verificar(bool(retirar.get("ok", false)), "retirar item do baú funciona")
	_verificar(int(heroi["inventario"].get("espada_ferro", 0)) == 1,
		"o item volta para a mochila")
	_verificar(Armazenamento.unidades_bau(heroi, "base") == 0, "o baú fica vazio após a retirada")
	# Compartimento do refúgio não aceita arma.
	var errado := Armazenamento.guardar(heroi, "refugio", "espada_ferro", 1, catalogo, dados)
	_verificar(not bool(errado.get("ok", false)), "o refúgio recusa item fora do compartimento")
	# Transferência entre baús não perde item.
	Armazenamento.guardar(heroi, "base", "madeira_bruta", 3, catalogo, dados)
	var transferir := Armazenamento.transferir(heroi, "base", "refugio", "madeira_bruta", 2, catalogo, dados)
	_verificar(bool(transferir.get("ok", false)), "transferir madeira da base para o refúgio funciona")
	_verificar(int(Armazenamento.itens_bau(heroi, "base").get("madeira_bruta", 0)) == 1,
		"a base mantém o restante após a transferência")
	_verificar(int(Armazenamento.itens_bau(heroi, "refugio").get("madeira_bruta", 0)) == 2,
		"o refúgio recebe a quantidade transferida")
	_verificar(Armazenamento.peso_mochila(heroi, catalogo, dados) > 0.0, "o peso da mochila é calculado")
	# Capacidade do baú de caravana.
	var cheio := _personagem()
	Armazenamento.normalizar_personagem(cheio, dados)
	Inventario.adicionar_item(cheio, "madeira_bruta", 80, catalogo)
	var excesso := Armazenamento.guardar(cheio, "caravana", "madeira_bruta", 80, catalogo, dados)
	_verificar(not bool(excesso.get("ok", false)), "o baú recusa carga acima da capacidade")
	_verificar(Armazenamento.texto_painel(heroi, catalogo, dados).contains("Peso da mochila"),
		"o painel de baús mostra o peso")


func _testar_acessibilidade() -> void:
	var heroi := _personagem()
	var dados := Localizacao.carregar_dados()
	Localizacao.normalizar_personagem(heroi, dados)
	_verificar(Localizacao.config_visual(heroi, dados).get("fonte_base") == 16,
		"a fonte base começa em 16")
	var ajuste := Localizacao.definir_acessibilidade(heroi, "escala_ui", 1.25, dados)
	_verificar(bool(ajuste.get("ok", false)), "a escala de UI aceita 125%")
	_verificar(Localizacao.config_visual(heroi, dados).get("fonte_base") == 20,
		"125% aumentam a fonte para 20")
	Localizacao.definir_acessibilidade(heroi, "escala_ui", 9.0, dados)
	_verificar(is_equal_approx(Localizacao.escala_ui(heroi), 1.5), "a escala é limitada a 150%")
	Localizacao.definir_acessibilidade(heroi, "alto_contraste", true, dados)
	_verificar(bool(Localizacao.config_visual(heroi, dados).get("alto_contraste", false)),
		"o alto contraste fica ativo")
	Localizacao.definir_acessibilidade(heroi, "modo_daltonico", true, dados)
	var cor := Localizacao.cor_raridade_acessivel("Raro", heroi)
	_verificar(cor != Color.WHITE, "o modo daltônico troca a paleta de raridade")
	var controle := Control.new()
	root.add_child(controle)
	var config := Localizacao.aplicar_acessibilidade(controle, heroi, dados)
	_verificar(controle.theme != null and controle.theme.default_font_size == int(config.get("fonte_base", 0)),
		"a acessibilidade aplica a fonte no tema da interface")
	var global := Localizacao.aplicar_global(heroi, dados)
	_verificar(ThemeDB.fallback_font_size == int(global.get("fonte_base", 0)),
		"a escala vira fonte global do HUD")
	controle.queue_free()
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	_verificar(is_equal_approx(Localizacao.escala_ui(salvo), 1.5), "a escala persiste no save")
	_verificar(bool((salvo["configuracoes"]["acessibilidade"] as Dictionary).get("modo_daltonico", false)),
		"o modo daltônico persiste no save")
	await process_frame


func _testar_codex() -> void:
	var dados := Codex.carregar_dados()
	var heroi := _personagem()
	Codex.normalizar_personagem(heroi, dados)
	var primeira := Codex.registrar_item(heroi, "espada_ferro", dados)
	_verificar(bool(primeira.get("novo", false)), "a primeira coleta desbloqueia a entrada")
	var segunda := Codex.registrar_item(heroi, "espada_ferro", dados)
	_verificar(not bool(segunda.get("novo", false)), "registrar de novo não duplica a entrada")
	_verificar(Codex.desbloqueado(heroi, "item", "espada_ferro"), "o item fica desbloqueado")
	var progresso := Codex.progresso(heroi, dados)
	_verificar(int(progresso.get("desbloqueados", 0)) >= 1, "o progresso conta a entrada")
	var catalogo := Inventario.carregar_catalogo()
	var novos := Codex.sincronizar_inventario(heroi, catalogo, dados)
	_verificar(novos >= 1, "sincronizar a mochila cataloga itens ainda não vistos")
	var itens := Codex.entradas(heroi, dados, "item")
	var so_itens := true
	for entrada in itens:
		if str((entrada as Dictionary).get("categoria", "")) != "item":
			so_itens = false
	_verificar(so_itens and not itens.is_empty(), "o filtro de categoria mostra só itens")
	var busca := Codex.entradas(heroi, dados, "todos", "prata")
	_verificar(busca.size() == 1 and str((busca[0] as Dictionary).get("id", "")) == "lamina_prata",
		"a busca encontra a Lâmina de Prata")
	var mob := Codex.registrar_mob(heroi, "lobo_cinzento", dados)
	_verificar(bool(mob.get("novo", false)), "matar um lobo desbloqueia o bestiário")
	SaveSystem.salvar(heroi)
	var salvo := SaveSystem.carregar()
	_verificar(Codex.desbloqueado(salvo, "mob", "lobo_cinzento"), "o codex persiste no save")
	# Marcos 22/37/58-69: abrir o painel registra a Ascensão e o planeta atual.
	var deus := _personagem()
	deus["ascensao"] = {"concluida": true, "raca_id": "elfos", "deus": "Sylvana, a Flecheira"}
	deus["deus"] = true
	SaveSystem.salvar(deus)
	var painel: Node = load("res://scenes/CodexPainel.tscn").instantiate()
	root.add_child(painel)
	await process_frame
	await process_frame
	var carregado := painel.get("personagem") as Dictionary
	_verificar(Codex.desbloqueado(carregado, "deus", "deus_elfos"),
		"o painel registra o deus da Ascensão")
	_verificar(Codex.desbloqueado(carregado, "planeta", "planeta_vale"),
		"o painel registra o planeta atual")
	painel.queue_free()
	await process_frame


func _testar_paineis() -> void:
	var heroi := _personagem()
	heroi["equipamento"] = {"arma": "espada_ferro", "armadura": "armadura_couro", "acessorio": "anel_ferro"}
	heroi["inventario"]["espada_ferro"] = 0
	var dados_codex := Codex.carregar_dados()
	Codex.normalizar_personagem(heroi, dados_codex)
	Codex.sincronizar_inventario(heroi, Inventario.carregar_catalogo(), dados_codex)
	SaveSystem.salvar(heroi)

	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame
	var botao: Button = cena.get("botao_codex") as Button
	_verificar(botao != null, "o painel do reino cria o botão do Codex")
	var resumo_conjuntos: Label = cena.get("rotulo_conjuntos") as Label
	_verificar(resumo_conjuntos != null and resumo_conjuntos.text.contains("Sentinela"),
		"o inventário mostra o conjunto ativo")
	var resumo_baus: Label = cena.get("rotulo_armazenamento") as Label
	_verificar(resumo_baus != null and resumo_baus.text.contains("Baú da Base"),
		"o inventário mostra os baús")
	var jogador: Node = cena.get("jogador_atual") as Node
	_verificar(jogador != null and jogador.has_method("atualizar_equipamento_visual"),
		"o jogador expõe o equipamento visível")
	cena.call("_atualizar_visual_equipamento")
	var visual: Node3D = null
	if jogador != null:
		visual = jogador.get("_animado") as Node3D
	_verificar(visual != null and EquipVisual.contar_pecas(visual) > 0,
		"o jogador no mundo recebe as peças equipadas")
	cena.queue_free()
	await process_frame

	var codex: Node = load("res://scenes/CodexPainel.tscn").instantiate()
	root.add_child(codex)
	await process_frame
	await process_frame
	var progresso: Label = codex.get("rotulo_progresso") as Label
	var lista: VBoxContainer = codex.get("lista_entradas") as VBoxContainer
	var campo: LineEdit = codex.get("campo_busca") as LineEdit
	_verificar(progresso != null and progresso.text.contains("Codex"), "o painel do Codex mostra o progresso")
	_verificar(lista != null and lista.get_child_count() > 0, "o painel lista entradas do codex")
	if campo != null:
		codex.call("_ao_buscar", "prata")
	_verificar(lista != null and lista.get_child_count() == 1, "a busca do painel filtra para uma entrada")
	codex.queue_free()
	await process_frame
	_limpar_save()


func _testar_combate_equipamento() -> void:
	var heroi := _personagem()
	heroi["equipamento"] = {"arma": "espada_ferro", "armadura": "armadura_couro", "acessorio": "anel_ferro"}
	SaveSystem.salvar(heroi)
	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	await process_frame
	var modelo: Node3D = combate.get("modelo_jogador") as Node3D
	_verificar(modelo != null, "o combate por turnos cria o modelo do jogador")
	_verificar(modelo != null and EquipVisual.contar_pecas(modelo) >= 3,
		"o equipamento aparece também no combate por turnos")
	combate.queue_free()
	await process_frame
