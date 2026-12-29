class_name SettingsStore extends RefCounted
## The player's settings (including the last acknowledged patch notes) must
## survive an interrupted write just like the separate game save.
const MAX_BYTES := 65536

static func read_one(path: String) -> Variant:
	var f := FileAccess.open(path,FileAccess.READ)
	if f == null or f.get_length() <= 0 or f.get_length() > MAX_BYTES:
		return null
	var j := JSON.new()
	if j.parse(f.get_as_text()) != OK or not j.data is Dictionary:
		return null
	return j.data

static func read(path: String) -> Variant:
	var data = read_one(path)
	return data if data != null else read_one(path+".bak")

static func write(path: String, value: Dictionary) -> Error:
	var text := JSON.stringify(value)
	if text.to_utf8_buffer().size() > MAX_BYTES:
		return ERR_INVALID_DATA
	var current = read_one(path)
	# UI transitions can save the exact same settings repeatedly. Don't write
	# unchanged bytes, particularly on phones with limited storage or battery.
	if current != null and FileAccess.get_file_as_string(path) == text:
		return OK
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(text)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK or read_one(temp) == null:
		DirAccess.remove_absolute(temp)
		return ERR_FILE_CANT_WRITE if err == OK else err
	# Never replace the only known-good backup with a damaged primary.
	if current != null:
		err = DirAccess.copy_absolute(path,path+".bak")
		if err != OK:
			DirAccess.remove_absolute(temp)
			return err
	err = DirAccess.rename_absolute(temp,path)
	if err != OK:
		DirAccess.remove_absolute(temp)
	return err
