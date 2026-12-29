class_name LiteMipMath extends RefCounted
## A Lite texture omits unavailable high-detail mip levels. Shift the local
## read index so original Low/Potato requests still select identical bytes.
static func relative_cut(requested: int, omitted: int) -> int:
	return maxi(0,requested-omitted)
