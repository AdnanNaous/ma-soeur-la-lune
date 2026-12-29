class_name HDBackgroundRuntime extends Node
## Optional image-only textures, never mounted as code. Decode on a bounded
## worker and upload one picture per loading frame. No automatic networking.
var textures := {}
var task := -1
var results := []
var preparing := false
var download: HDBackgroundDownload
const MAX_DECODED := 20_000_000
func _ready() -> void:
	download = HDBackgroundDownload.new()
	add_child(download)
func _exit_tree() -> void:
	if task >= 0:
		WorkerThreadPool.wait_for_task_completion(task)
func _decode() -> void:
	var bytes := 0
	var verified := HDBackgroundPack.all_ready()
	var out := []
	if verified:
		for name_ in HDBackgroundPack.PICTURES:
			var image := HDBackgroundPack.image_for(name_)
			if image == null:
				out.clear()
				break
			bytes += image.get_data_size()
			if bytes > MAX_DECODED:
				out.clear()
				break
			out.append([name_,image])
	results = out
func prepare(high: bool) -> void:
	if preparing:
		return
	textures.clear()
	if not high or not OS.has_feature("android"):
		return
	preparing = true
	results = []
	task = WorkerThreadPool.add_task(_decode,false,"Optional HD backgrounds")
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	if results.size() == HDBackgroundPack.PICTURES.size():
		var next := {}
		for pair in results:
			var tex := ImageTexture.create_from_image(pair[1])
			if tex == null:
				next.clear()
				break
			next[pair[0]] = tex
			await get_tree().process_frame
		if next.size() == HDBackgroundPack.PICTURES.size():
			textures = next
	results.clear()
	preparing = false
func image_texture(name_: String) -> Texture2D:
	# Only an entire prepared set is eligible. Otherwise bundled art is used.
	if textures.size() != HDBackgroundPack.PICTURES.size():
		return null
	return textures.get(name_)
