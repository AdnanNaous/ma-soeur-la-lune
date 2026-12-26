extends Node
## A place to look at one thing closely while hunting a fault.  --test=probe
var t
func run() -> void:
	await t.start(t.state("lake",{"cp":"village"}))
	print("PROBE ",t.p().position," ",t.stuck())
