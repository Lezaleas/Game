extends Node
class_name TestScene

## Base class for the test scenes. Override run(), which can wait, and call check() for each thing to test.
## The game closes at the end, with an error code if something failed

const MAX_SHOWN = 5 # how many problems of each check are printed

var _failed := false

func _ready() -> void:
	await run()
	print("TESTS ", "FAILED" if _failed else "passed")
	get_tree().quit(1 if _failed else 0)

func run() -> void:
	pass

## a check passes if there are no problems
func check(title: String, problems: PackedStringArray) -> void:
	print("%s  %s" % ["ok    " if problems.is_empty() else "FAILED", title])
	for problem in problems.slice(0, MAX_SHOWN):
		print("          ", problem)
	if problems.size() > MAX_SHOWN:
		print("          and %d more" % (problems.size() - MAX_SHOWN))
	_failed = _failed or not problems.is_empty()
