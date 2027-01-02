extends RefCounted
## Optional support. Only the Credits row calls this fixed external link.
const URL := "https://ko-fi.com/vc351"

static func open() -> Error:
	return OS.shell_open(URL)
