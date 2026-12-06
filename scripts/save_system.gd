extends RefCounted

# Salvamento único em user:// para manter compatibilidade com os dados já criados.
# Marco 70: versão de save, migrações encadeadas, backup automático e
# recuperação de arquivo corrompido. O backup nunca é apagado ao salvar, mas
# também não é restaurado sozinho quando o arquivo principal simplesmente não
# existe — isso evita ressuscitar um personagem que o jogador apagou.
const CAMINHO_SAVE := "user://personagem.json"
const CAMINHO_TEMP := "user://personagem.tmp"
const CAMINHO_BACKUP := "user://personagem.bak"
const VERSAO_SAVE := 3
const MIGRACOES := ["1->2", "2->3"]


static func existe_save() -> bool:
	return FileAccess.file_exists(CAMINHO_SAVE)


static func versao_salva() -> int:
	var dados := _ler_arquivo(CAMINHO_SAVE)
	if dados.is_empty():
		return 0
	return int(dados.get("_versao_save", 1))


static func _ler_arquivo(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho):
		return {}
	var arquivo := FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return {}
	var dados: Variant = JSON.parse_string(arquivo.get_as_text())
	if dados is Dictionary:
		return dados
	return {}


static func validar(dados: Dictionary) -> bool:
	if dados.is_empty():
		return false
	var nome := str(dados.get("nome", ""))
	var raca := str(dados.get("raca_id", dados.get("raca", "")))
	return not nome.is_empty() and not raca.is_empty()


static func carregar() -> Dictionary:
	if not existe_save():
		return {}
	var dados := _ler_arquivo(CAMINHO_SAVE)
	if not validar(dados):
		# Arquivo principal corrompido ou incompleto: tenta o backup.
		var backup := _ler_arquivo(CAMINHO_BACKUP)
		if validar(backup):
			_copiar(CAMINHO_BACKUP, CAMINHO_SAVE)
			dados = backup
		else:
			push_error("O arquivo salvo existe, mas não contém um personagem válido.")
			return {}
	var migrado := migrar(dados)
	if not validar(migrado):
		return {}
	return migrado


static func _copiar(origem: String, destino: String) -> bool:
	var erro := DirAccess.copy_absolute(
		ProjectSettings.globalize_path(origem),
		ProjectSettings.globalize_path(destino)
	)
	return erro == OK


static func migrar(dados: Dictionary) -> Dictionary:
	var registro := dados.duplicate(true)
	var versao := int(registro.get("_versao_save", 1))
	var feitas: Array = registro.get("_migracoes", []) if registro.get("_migracoes") is Array else []
	if versao < 2:
		if not registro.has("raca_id") and registro.has("raca"):
			registro["raca_id"] = registro["raca"]
		if not registro.get("inventario") is Dictionary:
			registro["inventario"] = {}
		if not registro.get("equipamento") is Dictionary:
			registro["equipamento"] = {"arma": "", "armadura": "", "acessorio": ""}
		if not registro.get("estados") is Dictionary:
			registro["estados"] = {}
		if not feitas.has("1->2"):
			feitas.append("1->2")
		versao = 2
	if versao < 3:
		# A versão 3 apenas carimba metadados; os sistemas novos normalizam
		# suas próprias seções, então saves antigos continuam abrindo.
		if not registro.get("rts") is Dictionary:
			registro["rts"] = {}
		if not registro.get("cosmos") is Dictionary:
			registro["cosmos"] = {}
		if not feitas.has("2->3"):
			feitas.append("2->3")
		versao = 3
	registro["_migracoes"] = feitas
	registro["_versao_save"] = VERSAO_SAVE
	return registro


static func recuperar_backup() -> bool:
	var backup := _ler_arquivo(CAMINHO_BACKUP)
	if not validar(backup):
		return false
	return _copiar(CAMINHO_BACKUP, CAMINHO_SAVE)


static func salvar(personagem: Dictionary) -> bool:
	if personagem.is_empty():
		return false
	var registro := personagem.duplicate(true)
	registro = migrar(registro)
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
	var havia_save := FileAccess.file_exists(CAMINHO_SAVE)
	if havia_save:
		# Renomear é atômico no mesmo volume e evita uma janela em que o save
		# principal não existe. O backup permanece no disco após o sucesso.
		if FileAccess.file_exists(CAMINHO_BACKUP):
			DirAccess.remove_absolute(caminho_backup)
		var erro_backup := DirAccess.rename_absolute(caminho_save, caminho_backup)
		if erro_backup != OK:
			push_error("Não foi possível proteger o salvamento anterior.")
			return false

	var erro_final := DirAccess.rename_absolute(caminho_temp, caminho_save)
	if erro_final != OK:
		if havia_save and FileAccess.file_exists(CAMINHO_BACKUP):
			DirAccess.rename_absolute(caminho_backup, caminho_save)
		push_error("Não foi possível concluir o salvamento do personagem.")
		return false
	return true
