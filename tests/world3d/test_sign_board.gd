extends GutTest


func test_panel_sign_stands_on_posts() -> void:
	var reader: DataReader = DataReader.new()
	var sign_def: SignDef = SignDef.from_dict({"text": "TRAVAUX", "pos": [0, 1.35, 0], "size": 26,
			"panel": [2.5, 0.62], "panel_color": "#f2c200"}, "test", reader)
	assert_true(sign_def.has_panel())
	var board: Node3D = autofree(SignBoard.build(sign_def))
	assert_eq(board.get_child_count(), 3, "Une plaque et deux poteaux jusqu'au sol.")
	var label: Label3D = autofree(SceneKit.sign_label(sign_def))
	assert_eq(label.outline_size, 0, "Lettrage peint, sans contour.")


func test_plain_sign_has_no_panel() -> void:
	var reader: DataReader = DataReader.new()
	var sign_def: SignDef = SignDef.from_dict({"text": "Enseigne", "pos": [0, 3, 0]}, "test", reader)
	assert_false(sign_def.has_panel())
