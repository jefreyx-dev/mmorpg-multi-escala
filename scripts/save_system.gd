extends RefCounted

# Salvamento único em user:// para manter compatibilidade com os dados já criados.
const CAMINHO_SAVE := "user://personagem.json"
const CAMINHO_TEMP := "user://personagem.tmp"
const CAMINHO_BACKUP := "user://personagem.bak"
const VERSAO_SAVE := 2


static func existe_save() -> bool:
	if FileAccess.file_exists(CAMINHO_SAVE):
		return true
	# Recupera o backup se o jogo foi fechado entre os dois renomes do salvamento.
	if not FileAccess.file_exists(CAMINHO_BACKUP):
		return false
	var erro := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(CAMINHO_BACKUP),
		ProjectSettings.globalize_path(CAMINHO_SAVE)
	)
	return erro == OK and FileAccess.file_exists(CAMINHO_SAVE)


static func carregar() -> Dictionary:
	if not existe_save():
		return {}
	var arquivo := FileAccess.open(CAMINHO_SAVE, FileAccess.READ)
	if arquivo == null:
		push_error("Não foi possível abrir o arquivo salvo do personagem.")
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary and dados.has("nome") and dados.has("raca_id"):
		return dados
	push_error("O arquivo salvo existe, mas não contém um personagem válido.")
	return {}


static func salvar(personagem: Dictionary) -> bool:
	if personagem.is_empty():
		return false
	var registro := personagem.duplicate(true)
	registro["_versao_save"] = VERSAO_SAVE
	registro["_salvo_em_utc"] = Time.get_datetime_string_from_system(true)

	var arquivo := FileAccess.open(CAMINHO_TEMP, FileAccess.WRITE)
	if arquivo == null:
		push_error("Não foi possível criar o arquivo temporário do salvamento.")
		return false
	arquivo.store_string(JSON.stringify(registro, "\t"))
	arquivo.flush()
	arquivo.close()

	var caminho_save := ProjectSettings.globalize_path(CAMINHO_SAVE)
	var caminho_temp := ProjectSettings.globalize_path(CAMINHO_TEMP)
	var caminho_backup := ProjectSettings.globalize_path(CAMINHO_BACKUP)
	if FileAccess.file_exists(CAMINHO_BACKUP):
		DirAccess.remove_absolute(caminho_backup)

	var havia_save := existe_save()
	if havia_save:
		var erro_backup := DirAccess.rename_absolute(caminho_save, caminho_backup)
		if erro_backup != OK:
			push_error("Não foi possível proteger o salvamento anterior.")
			return false

	var erro_final := DirAccess.rename_absolute(caminho_temp, caminho_save)
	if erro_final != OK:
		if havia_save:
			DirAccess.rename_absolute(caminho_backup, caminho_save)
		push_error("Não foi possível concluir o salvamento do personagem.")
		return false

	if FileAccess.file_exists(CAMINHO_BACKUP):
		DirAccess.remove_absolute(caminho_backup)
	return true
