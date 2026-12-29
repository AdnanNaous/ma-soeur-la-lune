extends Node
var checks := 0
var failures := 0
func check(ok: bool, id: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(id)
func _ready() -> void:
	check(Epilogue.credit_duration(true)==40.0,"mobile credits duration")
	check(Epilogue.credit_duration(false)==100.0,"desktop credits unchanged")
	check(Epilogue.page_scroll(0,800,2000)==0.0,"valid scroll retained")
	check(Epilogue.page_scroll(100,800,2000)==40.0,"top bound")
	check(Epilogue.page_scroll(-3000,800,2000)==-1230.0,"bottom reachable")
	check(Epilogue.page_scroll(-100,800,400)==40.0,"short letter no invalid clamp")
	check(not Epilogue.automatic_letter_close(true,false,false,1000,126),"manual mobile letter never forced closed")
	check(Epilogue.automatic_letter_close(false,false,false,131,126),"desktop timeout retained")
	check(not Epilogue.automatic_letter_close(false,false,false,130,126),"desktop exact timeout threshold")
	check(Epilogue.automatic_letter_close(true,true,false,131,126),"mobile automated pilot cannot hang")
	check(not Epilogue.automatic_letter_close(false,false,true,1000,126),"menu letter remains open")
	print("EPILOGUE_CHECKS=",checks," FAILURES=",failures)
	get_tree().quit(1 if failures else 0)
