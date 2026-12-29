extends Node
# 独立入口只启动街机，不创建村庄、剧情或存档节点。
var machine=preload("res://arcade/cabinet.gd").new()

func _ready() -> void:
	add_child(machine)
	machine.standalone=true
	machine.setup(null)
	machine.exit_requested.connect(Settings.finish)
	if "--training" in OS.get_cmdline_user_args():
		machine.select_mode(3)
		machine.pick(2)
		machine.pick(6)

func _input(event:InputEvent) -> void:
	if Settings.visible: return
	if event is InputEventKey and not event.echo:
		machine.key(event)
		get_viewport().set_input_as_handled()
