extends VBoxContainer
## Windows-inspired VM Desktop: CMD/PowerShell, Explorer, Task Manager, Event Viewer, Registry.

const WinShell := preload("res://scripts/os/windows/win_shell.gd")

var shell := WinShell.new()
var output := RichTextLabel.new()
var prompt := Label.new()
var input := LineEdit.new()
var cmd_app := VBoxContainer.new()
var explorer_app := HSplitContainer.new()
var files := ItemList.new()
var preview := TextEdit.new()
var sys_view := TextEdit.new()
var here := "C:\\Users\\Trace"

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	var badge := Label.new()
	badge.text = "WIN-TRACE (Windows VM)"
	badge.modulate = Color(0.38, 0.72, 1.0)
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(badge)

	for item in [
		["CMD / PS", func(): _show("cmd")],
		["Explorer", func(): _show("exp")],
		["Task Mgr", func(): _show_sys("tasklist")],
		["Event Viewer", func(): _show_sys("wevtutil qe all")],
		["Registry", func(): _show_sys("reg query HKLM\\SOFTWARE\\Blacktrace")],
	]:
		var b := Button.new()
		b.text = item[0]
		b.pressed.connect(item[1])
		bar.add_child(b)

	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "monospace"])

	cmd_app.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cmd_app)
	output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	output.scroll_following = true
	output.selection_enabled = true
	output.add_theme_font_override("normal_font", mono)
	output.add_text("Microsoft Windows [BLACKTRACE VM]\nType 'help' or 'powershell'.\n\n")
	cmd_app.add_child(output)

	var row := HBoxContainer.new()
	cmd_app.add_child(row)
	prompt.text = shell.prompt()
	prompt.add_theme_font_override("font", mono)
	row.add_child(prompt)
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.set("keep_editing_on_text_submit", true)
	input.add_theme_font_override("font", mono)
	input.text_submitted.connect(_submit)
	row.add_child(input)

	explorer_app.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(explorer_app)
	for c in [files, preview]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		explorer_app.add_child(c)
	preview.editable = false
	preview.add_theme_font_override("font", mono)
	files.item_activated.connect(_open)

	sys_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sys_view.editable = false
	sys_view.add_theme_font_override("font", mono)
	add_child(sys_view)

	_show("cmd")

func _show(mode: String) -> void:
	cmd_app.visible = mode == "cmd"
	explorer_app.visible = mode == "exp"
	sys_view.visible = mode == "sys"
	if mode == "cmd":
		input.grab_focus.call_deferred()
	elif mode == "exp":
		here = shell.cwd
		_refresh_files()

func _show_sys(cmd_line: String) -> void:
	_show("sys")
	sys_view.text = shell.run(cmd_line)

func _submit(line: String) -> void:
	output.add_text(shell.prompt() + line + "\n")
	var res := shell.run(line)
	if "\f" in res:
		output.clear()
		res = ""
	output.add_text(res)
	input.clear()
	prompt.text = shell.prompt()
	input.grab_focus.call_deferred()

func _refresh_files() -> void:
	files.clear()
	if here != "C:":
		files.add_item("..")
	var n := shell.fs.lookup(here, shell.user)
	if n.is_empty() or not n.has("children"):
		return
	var names: Array = n.children.keys()
	names.sort()
	for name in names:
		files.add_item(name + ("\\" if n.children[name].has("children") else ""))

func _open(idx: int) -> void:
	var item := files.get_item_text(idx).trim_suffix("\\")
	var path := shell.fs.norm_path(item, here)
	var n := shell.fs.lookup(path, shell.user)
	if n.is_empty():
		preview.text = shell.fs.error
	elif n.has("children"):
		here = path
		_refresh_files()
	else:
		preview.text = n.content
