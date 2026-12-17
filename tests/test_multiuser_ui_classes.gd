extends AutoworkTest


func test_dock_class_registered_and_instantiable() -> void:
	assert_true(ClassDB.class_exists("MultiuserEditorDock"), "MultiuserEditorDock should be registered")
	assert_true(ClassDB.is_parent_class("MultiuserEditorDock", "VBoxContainer"), "MultiuserEditorDock should inherit VBoxContainer")
	assert_true(ClassDB.can_instantiate("MultiuserEditorDock"), "MultiuserEditorDock should be instantiable")

	var dock: Node = ClassDB.instantiate("MultiuserEditorDock")
	assert_not_null(dock, "MultiuserEditorDock should instantiate")
	assert_true(dock is VBoxContainer)
	dock.free()


func test_ghost_cursor_overlay_registered_and_instantiable() -> void:
	assert_true(ClassDB.class_exists("MultiuserEditorGhostCursorOverlay"), "MultiuserEditorGhostCursorOverlay should be registered")
	assert_true(ClassDB.is_parent_class("MultiuserEditorGhostCursorOverlay", "Control"), "MultiuserEditorGhostCursorOverlay should inherit Control")
	assert_true(ClassDB.can_instantiate("MultiuserEditorGhostCursorOverlay"), "MultiuserEditorGhostCursorOverlay should be instantiable")

	var overlay: Node = ClassDB.instantiate("MultiuserEditorGhostCursorOverlay")
	assert_not_null(overlay, "MultiuserEditorGhostCursorOverlay should instantiate")
	assert_true(overlay is Control)
	overlay.free()


func test_settings_inspector_plugin_registered_and_instantiable() -> void:
	assert_true(ClassDB.class_exists("MultiuserEditorSettingsInspectorPlugin"), "MultiuserEditorSettingsInspectorPlugin should be registered")
	assert_true(ClassDB.is_parent_class("MultiuserEditorSettingsInspectorPlugin", "EditorInspectorPlugin"), "Should inherit EditorInspectorPlugin")
	assert_true(ClassDB.can_instantiate("MultiuserEditorSettingsInspectorPlugin"), "Should be instantiable")

	var inspector_plugin = ClassDB.instantiate("MultiuserEditorSettingsInspectorPlugin")
	assert_not_null(inspector_plugin)
	assert_true(inspector_plugin is RefCounted, "EditorInspectorPlugin should be RefCounted")


func test_settings_ui_registered_and_instantiable() -> void:
	assert_true(ClassDB.class_exists("MultiuserEditorSettingsUI"), "MultiuserEditorSettingsUI should be registered")
	assert_true(ClassDB.is_parent_class("MultiuserEditorSettingsUI", "MarginContainer"), "MultiuserEditorSettingsUI should inherit MarginContainer")
	assert_true(ClassDB.can_instantiate("MultiuserEditorSettingsUI"), "MultiuserEditorSettingsUI should be instantiable")

	var settings_ui: Node = ClassDB.instantiate("MultiuserEditorSettingsUI")
	assert_not_null(settings_ui, "MultiuserEditorSettingsUI should instantiate")
	assert_true(settings_ui is MarginContainer)
	settings_ui.free()
