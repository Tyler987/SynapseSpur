extends CanvasLayer
class_name MiddleOfScreenText

@export var default_duration: float = 2.0
@export var default_color: Color = Color.WHITE
@export var default_font_size: int = 24
@export var canvas_layer: int = 1000

var _label: Label
var _show_id: int = 0

# Displays text on the players screen over everything else
# called with "ShowText.show_text("<text to display>",Color.<color>,<amount of time the text stays on screen in seconds>,<font size>)"
# important note: you will need to type " + "\n" + " in order to print text on multiple lines
# example usage: ShowText.show_text("Basic test text" + "\n" + "for the screen",Color.YELLOW,3.0,50)
# this prints "Basic test text for the screen". "Basic test text" is on one line while "for the screen" is on another line. This text is yellow, has font size of 50, and stays on the screen for 3 seconds.

func _ready() -> void:
	layer = canvas_layer

	var root := Control.new()
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 0
	root.offset_top = 0
	root.offset_right = 0
	root.offset_bottom = 0
	add_child(root)

	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 0
	center.offset_top = 0
	center.offset_right = 0
	center.offset_bottom = 0
	root.add_child(center)

	_label = Label.new()
	_label.name = "Label"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.text = ""
	_label.visible = false
	center.add_child(_label)


func show_text(text: String, font_color: Color = default_color, duration: float = default_duration, font_size: int = default_font_size) -> void:
	_show_id += 1
	var this_show_id := _show_id

	if not is_inside_tree():
		await ready

	_label.text = text
	_label.add_theme_color_override(&"font_color", font_color)
	_label.add_theme_font_size_override(&"font_size", font_size)
	_label.visible = true

	var seconds := maxf(0.0, duration)
	if seconds <= 0.0:
		return

	await get_tree().create_timer(seconds).timeout
	if this_show_id == _show_id:
		hide_text()


func hide_text() -> void:
	_label.visible = false
	_label.text = ""
