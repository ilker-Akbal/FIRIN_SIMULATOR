extends RefCounted
# Each owner releases only its own pause.
var manual := false
var panel := false
var background := false
var unfocused := false
var report := false
var native := false

func active() -> bool:
	return manual or panel or background or unfocused or report or native
