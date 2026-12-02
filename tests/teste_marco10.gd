# Teste temporário do Marco 10 (executado com --headless --script).
# ATENÇÃO: sobrescreve e apaga user://personagem.json. Não rode com um save real.
extends SceneTree

const Cfg = preload("res://data/game_config.gd")
const SaveSystem = preload("res://scripts/save_system.gd")

var falhas := 0


func _initialize() -> void:
	_run()


func _verificar(condicao: bool, mensagem: String) -> void:
	if condicao:
		print("OK: ", mensagem)
	else:
		falhas += 1
		print("FALHOU: ", mensagem)


func _run() -> void:
	var personagem := {
		"nome": "Teste", "raca_id": "orcs", "raca": "Orcs", "genero": "Masculino",
		"atributos": {"forca": 16, "destreza": 9, "inteligencia": 6, "vitalidade": 15, "sabedoria": 8, "carisma": 6},
		"multiplicadores": {"forca": 2.0, "destreza": 1.0, "inteligencia": 1.0, "vitalidade": 1.5, "sabedoria": 1.0, "carisma": 1.0},
		"nivel": 12, "xp_atual": 0, "xp_total": 0, "pontos_atributo": 0,
		"pontos_habilidade": 0, "ranks_habilidade": {}, "classe_id": "", "inventario": {}
	}
	_verificar(SaveSystem.salvar(personagem), "save de teste criado")

	var cena: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(cena)
	await process_frame

	# Migração: 5 x 11 níveis = 55 pontos, nada gasto.
	_verificar(int(cena.personagem["pontos_atributo"]) == 55, "migração devolveu 55 pontos (obtido: %d)" % int(cena.personagem["pontos_atributo"]))
	_verificar(bool(cena.personagem.get("marco10_migrado", false)), "flag de migração definida")
	_verificar(not cena.personagem.get("atributos_base", {}).is_empty(), "atributos_base preenchido")

	# Abrir ficha: zoom de perfil e nível guardado.
	_verificar(cena.painel_ficha.visible == false, "ficha começa fechada")
	cena._alternar_ficha()
	await process_frame
	_verificar(cena.painel_ficha.visible, "ficha abriu")
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_PERFIL, "câmera foi para o zoom de perfil")
	_verificar(int(cena.camera_rig.get("_nivel_guardado")) == Cfg.NIVEL_ZOOM_INICIAL, "zoom anterior guardado")
	_verificar(bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento bloqueado com a ficha aberta")

	# Personagem encara a câmera enquanto a aba está aberta.
	cena.jogador_atual.rotation.y = 0.0
	for i in 30:
		await physics_frame
	var camera := cena.get_viewport().get_camera_3d()
	var para_camera: Vector3 = camera.global_position - cena.jogador_atual.global_position
	para_camera.y = 0.0
	var angulo_esperado := atan2(-para_camera.x, -para_camera.z)
	_verificar(absf(angle_difference(cena.jogador_atual.rotation.y, angulo_esperado)) < 0.15, "personagem olhando para a câmera")

	# Prévia: +2 em Força não altera o personagem até confirmar.
	cena._ao_pedir_ponto("forca")
	cena._ao_pedir_ponto("forca")
	_verificar(int(cena._total_pontos_pendentes()) == 2, "dois pontos na prévia")
	_verificar(is_equal_approx(float(cena.personagem["atributos"]["forca"]), 16.0), "prévia não altera o atributo real")
	_verificar(is_equal_approx(float(cena._personagem_previa()["atributos"]["forca"]), 20.0), "prévia mostra Força 20")

	cena._confirmar_pontos_pendentes()
	_verificar(is_equal_approx(float(cena.personagem["atributos"]["forca"]), 20.0), "Força 20 após confirmar")
	_verificar(int(cena.personagem["pontos_atributo"]) == 53, "53 pontos restantes")
	_verificar(cena._total_pontos_pendentes() == 0, "prévia limpa após confirmar")

	# Fechar com prévia pendente confirma e devolve o zoom.
	cena._ao_pedir_ponto("destreza")
	cena._fechar_ficha()
	await process_frame
	_verificar(not cena.painel_ficha.visible, "ficha fechou")
	_verificar(not bool(cena.jogador_atual.get("interacao_bloqueada")), "movimento liberado ao fechar")
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_INICIAL, "zoom voltou ao nível escolhido")
	_verificar(is_equal_approx(float(cena.personagem["atributos"]["destreza"]), 10.0), "prévia pendente foi confirmada ao fechar")
	_verificar(int(cena.personagem["pontos_atributo"]) == 52, "52 pontos restantes")

	# Migração idempotente e compatível com save sem atributos_base.
	cena.personagem["marco10_migrado"] = false
	cena.personagem.erase("atributos_base")
	cena._migrar_marco10()
	_verificar(int(cena.personagem["pontos_atributo"]) == 52, "migração recalcula 52 pontos gastos")
	_verificar(not cena.personagem.get("atributos_base", {}).is_empty(), "base racial recuperada do JSON")

	# Alternar para habilidades fecha a ficha sem deixar zoom travado.
	cena._alternar_ficha()
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_PERFIL, "reabriu no zoom de perfil")
	cena._alternar_habilidades()
	_verificar(not cena.painel_ficha.visible and cena.painel_habilidades.visible, "K assume no lugar da ficha")
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_PERFIL, "K mantém o zoom de perfil")
	cena._alternar_habilidades()
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_INICIAL, "fechar K devolve o zoom normal")

	cena._alternar_inventario()
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_PERFIL, "I abre com zoom de perfil")
	cena._alternar_inventario()
	_verificar(int(cena.camera_rig.nivel) == Cfg.NIVEL_ZOOM_INICIAL, "fechar I devolve o zoom normal")

	cena.queue_free()
	await process_frame

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://personagem.json"))
	print("RESULTADO: %d falha(s)" % falhas)
	quit(0 if falhas == 0 else 1)
