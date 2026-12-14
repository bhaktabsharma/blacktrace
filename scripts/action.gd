extends StaticBody3D

var prompt := ""
var action: Callable

func interact(_player: Node) -> void:
	action.call()
