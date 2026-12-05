# Teste do Marco 17: Mana — Prece aos Deuses (Opção B).
# Cobre regras puras (oferenda, devoção, bênção, maldição, revive raro),
# a barra de canalização e o fluxo no mundo (santuário na Floresta).
extends SceneTree

const Prece = preload("res://scripts/prayer_system.gd")
const Inventario = preload("res://scripts/inventory_system.gd")
const SaveSystem = preload("res://scripts/save_system.gd")
const BarraPrece = preload("res://scripts/prayer_channel_bar.gd")
const Progressao = preload("res://scripts/character_progression.gd")
const SistemaRacas = preload("res://scripts/raca_system.gd")
const GeradorPlaneta = preload("res://scripts/planet_generator.gd")

var falhas := 0


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _initialize() -> void:
	_run()


func _personagem() -> Dictionary:
	return {
		"nome": "Borin", "raca_id": "anoes", "raca": "Anões", "genero": "Masculino",
		"atributos": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"atributos_base": {"forca": 15, "destreza": 8, "inteligencia": 8, "vitalidade": 16, "sabedoria": 8, "carisma": 5},
		"multiplicadores": {"forca": 1.5, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 2.0, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "",
		"historico_classes": [], "inventario": {
			"cristal_mana_pequeno": 4, "mana_concentrada": 2,
			"fragmento_arcano": 1, "nucleo_arcano": 2, "pocao_menor": 1,
		},
		"equipamento": {"arma": "picareta", "armadura": "", "acessorio": ""},
		"sorte_profissao": {}, "coletas_profissao": {}, "ferramenta_inicial_entregue": true,
		"desgaste_ferramentas": {}, "estados": {}, "estados_negativos": [], "mobs_respawn": {}
	}


func _run() -> void:
	# 1) Regras: normalização, oferenda certa, errada e rara bloqueada.
	var heroi := _personagem()
	Prece.normalizar_personagem(heroi)
	_verificar(heroi.has("devocao") and heroi.has("preces") and heroi.has("bencao"),
		"save ganha devoção, preces e bênção")
	_verificar(Prece.devocao(heroi) == 0, "devoção começa em 0")

	var certa := Prece.avaliar_oferta(heroi, "cristal_mana_pequeno")
	_verificar(bool(certa.get("ok", false)), "cristal de mana é oferenda válida")
	_verificar(str(certa.get("oferta", {}).get("tier", "")) == "fraca", "cristal é oferenda fraca")

	var errada := Prece.avaliar_oferta(heroi, "pocao_menor")
	_verificar(not bool(errada.get("ok", true)), "poção não é oferenda de mana")
	_verificar(bool(errada.get("maldicao", false)), "oferenda errada aplica maldição")

	var rara_bloqueada := Prece.avaliar_oferta(heroi, "nucleo_arcano")
	_verificar(not bool(rara_bloqueada.get("ok", true)), "oferenda rara exige devoção 5")
	_verificar(not bool(rara_bloqueada.get("maldicao", true)), "rara bloqueada não aplica maldição")

	# 2) Bênção base: +30% mana, expira em 5 min e cai no fim do combate.
	var agora := 200000.0
	var conclusao := Prece.concluir_prece(heroi, certa.get("oferta", {}), true, agora)
	_verificar(bool(conclusao.get("sucesso", false)), "canalização no verde conclui a prece")
	_verificar(Prece.devocao(heroi) == 1, "prece bem-sucedida soma +1 de devoção")
	var bencao := Prece.bencao_ativa(heroi, agora)
	_verificar(str(bencao.get("tipo", "")) == "base", "bênção base foi concedida")
	_verificar(is_equal_approx(Prece.multiplicador_mana_maxima(heroi, agora), 1.30),
		"bênção base dá +30% de mana máxima")
	_verificar(is_equal_approx(Prece.multiplicador_mana_maxima(heroi, agora + 301.0), 1.0),
		"bênção expira depois de 5 minutos")
	Prece.concluir_combate(heroi, agora)
	_verificar(Prece.bencao_ativa(heroi, agora).is_empty(), "bênção termina no fim do próximo combate")

	# 3) Maldição: −20% de mana máxima por 5 min.
	var maldito := _personagem()
	Prece.aplicar_maldicao(maldito, agora)
	_verificar(Prece.maldicao_ativa(maldito, agora), "maldição fica ativa")
	_verificar(is_equal_approx(Prece.multiplicador_mana_maxima(maldito, agora), 0.80),
		"maldição reduz a mana máxima em 20%")
	_verificar(not Prece.maldicao_ativa(maldito, agora + 301.0), "maldição expira em 5 minutos")

	# 4) Devoção 5: bênção rara e revive uma vez por dia.
	Prece.definir_devocao(heroi, 5)
	var rara := Prece.oferta_por_item("nucleo_arcano")
	var conclusao_rara := Prece.concluir_prece(heroi, rara, true, agora)
	_verificar(bool(conclusao_rara.get("sucesso", false)), "oferenda rara é aceita na devoção 5")
	var bencao_rara := Prece.bencao_ativa(heroi, agora)
	_verificar(str(bencao_rara.get("tipo", "")) == "rara", "bênção rara foi concedida")
	_verificar(Prece.reviver_disponivel(heroi, agora), "revive raro está disponível")
	_verificar(Prece.consumir_reviver(heroi, agora), "revive raro é consumido")
	_verificar(not Prece.consumir_reviver(heroi, agora), "revive não pode ser usado duas vezes no mesmo dia")
	_verificar(Prece.bencao_ativa(heroi, agora).is_empty(), "revive consome a bênção rara")
	_verificar(float(heroi.get("bencao_usada_em", 0.0)) > 0.0, "dia do revive fica registrado no save")

	# 5) Barra de canalização: verde conclui, fora falha.
	var barra: Control = BarraPrece.new()
	root.add_child(barra)
	barra.call("configurar", Prece.parametros_canalizacao(Prece.oferta_por_item("cristal_mana_pequeno")))
	barra.call("iniciar")
	barra.call("definir_posicao", 0.5)
	_verificar(str(barra.call("soltar")) == "verde", "soltar no verde conclui a canalização")
	barra.call("iniciar")
	barra.call("definir_posicao", 0.08)
	_verificar(str(barra.call("soltar")) == "fora", "soltar fora do verde falha")
	barra.queue_free()

	# 6) Mundo: santuário na Floresta, E ajoelha de frente e abre o painel.
	var heroi_mundo := _personagem()
	SaveSystem.salvar(heroi_mundo)
	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame
	await process_frame

	var santuario: Node = null
	for entrada in cena.get("santuarios"):
		if is_instance_valid(entrada):
			santuario = entrada
			break
	_verificar(santuario != null, "santuário foi criado na Floresta Sombria")
	if santuario == null:
		cena.queue_free()
		await process_frame
		quit(1)
		return
	_verificar(str(santuario.get("area_id")) == "floresta", "santuário pertence à Floresta Sombria")
	_verificar(is_equal_approx(santuario.global_position.y,
		GeradorPlaneta.altura(santuario.global_position.x, santuario.global_position.z)),
		"altura do santuário veio do terreno")

	for mob in cena.get("mobs_no_mundo"):
		if is_instance_valid(mob):
			mob.call("definir_disponivel", false)
	cena.jogador_atual.position = santuario.global_position + Vector3(2.2, 0.0, 0.0)
	await process_frame
	cena.call("_ao_pressionar_coletar")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "oferenda", "E abre o painel da prece")
	_verificar(cena.painel_prece.visible, "painel do santuário aparece")
	_verificar(bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento fica bloqueado na prece")
	_verificar(bool(cena.jogador_atual.get("ajoelhado")), "personagem ajoelha")
	_verificar(bool(cena.jogador_atual.get("_tem_ponto_olhar")), "personagem encara o altar")
	_verificar(bool(cena.camera_rig.get("_zoom_prece_ativo")), "câmera entra no zoom da prece")
	var direcao_camera: Vector3 = santuario.global_position - cena.jogador_atual.global_position
	direcao_camera.y = 0.0
	var angulo_esperado := atan2(direcao_camera.x, direcao_camera.z)
	_verificar(is_equal_approx(float(cena.camera_rig.rotation.y), angulo_esperado),
		"câmera fica no eixo personagem → altar, vendo o personagem de frente")
	_verificar(str(cena.rotulo_prece_titulo.text).contains("Deusa da Natureza"), "título mostra a deusa")

	# 7) Oferenda e canalização pelo painel; bênção salva no personagem.
	var antes := int(cena.personagem["inventario"].get("cristal_mana_pequeno", 0))
	cena.call("_ao_oferecer", "cristal_mana_pequeno")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "pronta", "oferenda deixa a prece pronta")
	_verificar(int(cena.personagem["inventario"].get("cristal_mana_pequeno", 0)) == antes - 1,
		"oferenda foi consumida")
	_verificar(cena.barra_prece.visible, "barra de canalização aparece")
	cena.call("_iniciar_canalizacao")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "canalizando", "segurar inicia a canalização")
	_verificar(bool(cena.barra_prece.get("ativa")), "bolinha da canalização está ativa")
	cena.barra_prece.call("definir_posicao", 0.5)
	cena.call("_soltar_canalizacao")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "resultado", "soltar no verde conclui a prece")
	_verificar(Prece.devocao(cena.personagem) == 1, "devoção foi para 1 no save do mundo")
	_verificar(not Prece.bencao_ativa(cena.personagem, Time.get_unix_time_from_system()).is_empty(),
		"bênção ficou ativa no personagem")
	_verificar(str(cena.rotulo_bencao.text).contains("Bênção"), "HUD mostra a bênção ativa")
	_verificar(SaveSystem.carregar().has("devocao"), "save gravou o campo devocao")

	# Fecha e confere que o personagem levanta e a câmera volta.
	cena.call("_fechar_prece")
	await process_frame
	_verificar(not cena.painel_prece.visible, "painel fecha ao sair")
	_verificar(not bool(cena.jogador_atual.get("ajoelhado")), "personagem levanta")
	_verificar(not bool(cena.camera_rig.get("_zoom_prece_ativo")), "câmera volta ao normal")

	# 8) Oferenda errada no mundo aplica maldição e consome o item.
	cena.call("_abrir_prece", santuario)
	await process_frame
	var pocoes := int(cena.personagem["inventario"].get("pocao_menor", 0))
	cena.call("_ao_oferecer", "pocao_menor")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "resultado", "oferenda errada encerra a prece")
	_verificar(Prece.maldicao_ativa(cena.personagem), "oferenda errada aplica maldição no mundo")
	_verificar(int(cena.personagem["inventario"].get("pocao_menor", 0)) == pocoes - 1,
		"oferenda errada foi consumida")

	# 9) Rara bloqueada não consome; na devoção 5 concede a bênção rara.
	cena.call("_fechar_prece")
	cena.call("_abrir_prece", santuario)
	await process_frame
	var nucleos := int(cena.personagem["inventario"].get("nucleo_arcano", 0))
	Prece.definir_devocao(cena.personagem, 1)
	cena.call("_ao_oferecer", "nucleo_arcano")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "oferenda", "rara bloqueada mantém o painel aberto")
	_verificar(int(cena.personagem["inventario"].get("nucleo_arcano", 0)) == nucleos,
		"rara bloqueada não consome o núcleo")

	Prece.definir_devocao(cena.personagem, 5)
	cena.call("_ao_oferecer", "nucleo_arcano")
	await process_frame
	_verificar(str(cena.get("_prece_estado")) == "pronta", "rara aceita na devoção 5")
	cena.call("_iniciar_canalizacao")
	cena.barra_prece.call("definir_posicao", 0.5)
	cena.call("_soltar_canalizacao")
	await process_frame
	var bencao_mundo := Prece.bencao_ativa(cena.personagem, Time.get_unix_time_from_system())
	_verificar(str(bencao_mundo.get("tipo", "")) == "rara", "mundo concede a bênção rara")

	# 10) Combate: bênção aplica +30% de mana e o revive raro funciona.
	Prece.definir_devocao(cena.personagem, 5)
	cena.personagem["maldicao_expira_em"] = 0.0
	SaveSystem.salvar(cena.personagem)
	cena.queue_free()
	await process_frame

	var combate: Node = load("res://scenes/Combat.tscn").instantiate()
	root.add_child(combate)
	await process_frame
	var derivados := Progressao.calcular_derivados(combate.personagem)
	var esperado := maxf(1.0, float(derivados["mana_maxima"]) \
		* SistemaRacas.multiplicador_mana_maxima(str(combate.personagem.get("raca_id", ""))) * 1.30)
	_verificar(is_equal_approx(float(combate.mana_maxima_jogador), esperado),
		"combate aplica +30% de mana máxima da bênção")
	combate.vida_jogador = 0
	_verificar(bool(combate.call("_tentar_reviver_bencao")), "bênção rara revive no combate")
	_verificar(combate.vida_jogador > 0, "revive devolve vida ao personagem")
	_verificar(Prece.bencao_ativa(combate.personagem, Time.get_unix_time_from_system()).is_empty(),
		"revive limpa a bênção rara")
	combate.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
