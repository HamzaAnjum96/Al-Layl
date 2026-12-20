extends RefCounted
## One small ConfigFile per profile, daily archive or control layout.
## The digest is a comment so builds that read plain INI still work. It
## catches a torn write even when the remaining lines parse successfully.
const HEADER := "; Al Layl save v1 "


static func _read(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		return null
	var text := raw.get_string_from_utf8()
	if text.begins_with(HEADER):
		var end := text.find("\n")
		if end < 0 or text.substr(HEADER.length(), end - HEADER.length()) != text.substr(end + 1).sha256_text():
			return null
	# Parse into a disposable file. A bad legacy line can leave valid but
	# incomplete sections in the parser, which must never become progress.
	var data := ConfigFile.new()
	if data.parse(text) != OK or data.get_sections().is_empty():
		return null
	return data


static func _publish(path: String, bytes: PackedByteArray) -> bool:
	var staging := path + ".tmp"
	var file := FileAccess.open(staging, FileAccess.WRITE)
	if not file:
		return false
	file.store_buffer(bytes)
	file.flush()
	file.close()
	if FileAccess.get_file_as_bytes(staging) != bytes:
		DirAccess.remove_absolute(staging)
		return false
	# Keep the exact bytes of any unreadable file for manual recovery.
	# Never replace the only copy if storage is too full to preserve it.
	if FileAccess.file_exists(path) and _read(path) == null:
		var damaged := path + ".damaged"
		var n := 0
		while FileAccess.file_exists(damaged):
			n += 1
			damaged = path + ".damaged.%d" % n
		if DirAccess.copy_absolute(path, damaged) != OK \
				or FileAccess.get_file_as_bytes(damaged) != FileAccess.get_file_as_bytes(path):
			DirAccess.remove_absolute(staging)
			return false
	if DirAccess.rename_absolute(staging, path) != OK:
		DirAccess.remove_absolute(staging)
		return false
	return true


static func restore(path: String) -> ConfigFile:
	var live := _read(path)
	if live:
		return live
	var backup := _read(path + ".bak")
	if not backup:
		return ConfigFile.new()
	if not _publish(path, FileAccess.get_file_as_bytes(path + ".bak")):
		push_warning("Using the backup. Could not restore " + path)
	return backup


static func save(path: String, data: ConfigFile) -> bool:
	var text := data.encode_to_text()
	var bytes := (HEADER + text.sha256_text() + "\n" + text).to_utf8_buffer()
	if data.get_sections().is_empty() or not _publish(path, bytes):
		return false
	# Update the mirror only after the verified primary has been published.
	if not _publish(path + ".bak", bytes):
		push_warning("Saved progress, but could not refresh the backup for " + path)
	return true
