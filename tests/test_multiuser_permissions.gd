extends AutoworkTest

var _perms = null


func _before_each() -> void:
	_perms = ClassDB.instantiate("MultiuserEditorPermissions")
	assert_not_null(_perms, "MultiuserEditorPermissions should instantiate")
	_perms.load_defaults()


func _after_each() -> void:
	_perms = null


func test_class_registration_and_role_enum_constants() -> void:
	assert_true(ClassDB.class_exists("MultiuserEditorPermissions"), "MultiuserEditorPermissions should be registered")
	assert_true(ClassDB.can_instantiate("MultiuserEditorPermissions"), "MultiuserEditorPermissions should be instantiable")
	assert_true(_perms is RefCounted, "MultiuserEditorPermissions should inherit RefCounted")

	assert_eq(MultiuserEditorPermissions.ROLE_NONE, 0, "ROLE_NONE should be 0")
	assert_eq(MultiuserEditorPermissions.ROLE_VIEWER, 1, "ROLE_VIEWER should be 1")
	assert_eq(MultiuserEditorPermissions.ROLE_EDITOR, 2, "ROLE_EDITOR should be 2")
	assert_eq(MultiuserEditorPermissions.ROLE_ADMIN, 4, "ROLE_ADMIN should be 4")


func test_role_string_conversions() -> void:
	assert_eq(MultiuserEditorPermissions.role_from_string("Viewer"), MultiuserEditorPermissions.ROLE_VIEWER)
	assert_eq(MultiuserEditorPermissions.role_from_string("viewer"), MultiuserEditorPermissions.ROLE_VIEWER)
	assert_eq(MultiuserEditorPermissions.role_from_string("  Editor  "), MultiuserEditorPermissions.ROLE_EDITOR)
	assert_eq(MultiuserEditorPermissions.role_from_string("editor"), MultiuserEditorPermissions.ROLE_EDITOR)
	assert_eq(MultiuserEditorPermissions.role_from_string("Admin"), MultiuserEditorPermissions.ROLE_ADMIN)
	assert_eq(MultiuserEditorPermissions.role_from_string("admin"), MultiuserEditorPermissions.ROLE_ADMIN)
	assert_eq(MultiuserEditorPermissions.role_from_string("Host"), MultiuserEditorPermissions.ROLE_ADMIN, "Legacy 'Host' alias should map to ROLE_ADMIN")
	assert_eq(MultiuserEditorPermissions.role_from_string("host"), MultiuserEditorPermissions.ROLE_ADMIN, "Lowercase 'host' alias should map to ROLE_ADMIN")
	assert_eq(MultiuserEditorPermissions.role_from_string(""), MultiuserEditorPermissions.ROLE_NONE)
	assert_eq(MultiuserEditorPermissions.role_from_string("SuperUser"), MultiuserEditorPermissions.ROLE_NONE)

	assert_eq(MultiuserEditorPermissions.role_to_string(MultiuserEditorPermissions.ROLE_VIEWER), "Viewer")
	assert_eq(MultiuserEditorPermissions.role_to_string(MultiuserEditorPermissions.ROLE_EDITOR), "Editor")
	assert_eq(MultiuserEditorPermissions.role_to_string(MultiuserEditorPermissions.ROLE_ADMIN), "Admin")
	assert_eq(MultiuserEditorPermissions.role_to_string(MultiuserEditorPermissions.ROLE_NONE), "None")
	assert_eq(MultiuserEditorPermissions.role_to_string(MultiuserEditorPermissions.ROLE_VIEWER | MultiuserEditorPermissions.ROLE_EDITOR), "None", "Composite mask should return 'None'")
	assert_eq(MultiuserEditorPermissions.role_to_string(999), "None", "Unknown bitmask should return 'None'")


func test_default_three_tier_matrix() -> void:
	var viewer_plus: int = MultiuserEditorPermissions.ROLE_VIEWER | MultiuserEditorPermissions.ROLE_EDITOR | MultiuserEditorPermissions.ROLE_ADMIN
	var editor_plus: int = MultiuserEditorPermissions.ROLE_EDITOR | MultiuserEditorPermissions.ROLE_ADMIN
	var admin_only: int = MultiuserEditorPermissions.ROLE_ADMIN

	# Viewer+ non-host-only actions.
	for action in ["handshake", "chat", "cursor_update", "select", "telemetry"]:
		assert_true(_perms.is_known_action(action), "Action '%s' should be known" % action)
		assert_false(_perms.is_host_only(action), "Action '%s' should not be host-only" % action)
		assert_eq(_perms.get_action_mask(action), viewer_plus, "Action '%s' mask should be VIEWER_PLUS" % action)
		assert_true(_perms.can_perform(action, "Viewer"), "Viewer should perform '%s'" % action)
		assert_true(_perms.can_perform(action, "Editor"), "Editor should perform '%s'" % action)
		assert_true(_perms.can_perform(action, "Admin"), "Admin should perform '%s'" % action)

	# Viewer+ host-only actions.
	for action in ["handshake_ack", "auth_challenge", "fs_snapshot_done", "file_reject", "project_settings_snapshot", "git_response"]:
		assert_true(_perms.is_known_action(action), "Action '%s' should be known" % action)
		assert_true(_perms.is_host_only(action), "Action '%s' should be host-only" % action)
		assert_eq(_perms.get_action_mask(action), viewer_plus)

	# Editor+ non-host-only actions.
	for action in ["property", "node_add", "node_delete", "crdt", "crdt_sync", "script_attach", "script_detach", "resource_sync", "tile_sync", "git_request", "magic_repair_request"]:
		assert_true(_perms.is_known_action(action), "Action '%s' should be known" % action)
		assert_false(_perms.is_host_only(action), "Action '%s' should not be host-only" % action)
		assert_eq(_perms.get_action_mask(action), editor_plus)
		assert_false(_perms.can_perform(action, "Viewer"), "Viewer must not perform '%s'" % action)
		assert_true(_perms.can_perform(action, "Editor"), "Editor should perform '%s'" % action)
		assert_true(_perms.can_perform(action, "Admin"), "Admin should perform '%s'" % action)

	# Admin-only host-only actions.
	for action in ["project_setting", "scene_sync", "fs_op", "fs_move", "fs_remove", "fs_refresh", "team_play_start", "team_play_stop", "magic_repair_start", "autowork_trigger", "global_undo"]:
		assert_true(_perms.is_known_action(action), "Action '%s' should be known" % action)
		assert_true(_perms.is_host_only(action), "Action '%s' should be host-only" % action)
		assert_eq(_perms.get_action_mask(action), admin_only)
		assert_false(_perms.can_perform(action, "Viewer"), "Viewer must not perform '%s'" % action)
		assert_false(_perms.can_perform(action, "Editor"), "Editor must not perform '%s'" % action)
		assert_true(_perms.can_perform(action, "Admin"), "Admin should perform '%s'" % action)


func test_unknown_actions_and_mask_queries() -> void:
	assert_false(_perms.is_known_action("nonexistent_action"), "Unknown action should not be known")
	assert_false(_perms.is_host_only("nonexistent_action"), "Unknown action should not be host-only")
	assert_eq(_perms.get_action_mask("nonexistent_action"), 0, "Unknown action mask should be 0")
	assert_false(_perms.can_perform("nonexistent_action", "Admin"), "Unknown action must return false")
	assert_false(_perms.can_perform_mask("chat", MultiuserEditorPermissions.ROLE_NONE), "ROLE_NONE cannot perform any action")
	assert_true(_perms.can_perform_mask("property", MultiuserEditorPermissions.ROLE_VIEWER | MultiuserEditorPermissions.ROLE_EDITOR), "Composite mask containing EDITOR should satisfy property")
	assert_false(_perms.can_perform_mask("scene_sync", MultiuserEditorPermissions.ROLE_VIEWER | MultiuserEditorPermissions.ROLE_EDITOR), "Composite mask without ADMIN cannot satisfy scene_sync")


func test_apply_overrides_and_host_only_widening_guard() -> void:
	# Restrict chat to Editor,Admin and mark property as host_only.
	_perms.apply_overrides("chat=Editor,Admin;property=Editor,Admin@host_only")
	assert_false(_perms.can_perform("chat", "Viewer"), "Override should remove Viewer from chat")
	assert_true(_perms.can_perform("chat", "Editor"), "Override should keep Editor on chat")
	assert_true(_perms.is_host_only("property"), "Override @host_only should flag property as host-only")

	# Wildcard '*' / 'all' grants all roles.
	_perms.apply_overrides("node_add=*")
	assert_true(_perms.can_perform("node_add", "Viewer"), "Wildcard override should allow Viewer")

	# Default allow_widen_host_only is false: attempting to widen host-only action to @any is refused.
	assert_false(_perms.get_allow_widen_host_only(), "allow_widen_host_only should default to false")
	_perms.apply_overrides("scene_sync=Editor,Admin@any")
	assert_true(_perms.is_host_only("scene_sync"), "Widening host-only action must be refused when allow_widen_host_only is false")
	assert_false(_perms.can_perform("scene_sync", "Editor"), "Refused override must not alter role mask")

	# Enabling allow_widen_host_only permits relaxing host-only to @any.
	_perms.set_allow_widen_host_only(true)
	assert_true(_perms.get_allow_widen_host_only())
	_perms.apply_overrides("scene_sync=Editor,Admin@any")
	assert_false(_perms.is_host_only("scene_sync"), "Widening host-only action should succeed when permitted")
	assert_true(_perms.can_perform("scene_sync", "Editor"), "Permitted override should update role mask")

	# Malformed and unknown entries are safely ignored.
	_perms.apply_overrides("unknown_action=Admin;malformed_no_equals;chat=InvalidRoleOnly;=Admin;")
	assert_false(_perms.is_known_action("unknown_action"))
	assert_true(_perms.can_perform("chat", "Editor"), "Malformed/invalid overrides should leave existing matrix intact")

	# load_defaults resets all overrides.
	_perms.load_defaults()
	assert_true(_perms.can_perform("chat", "Viewer"), "load_defaults should restore Viewer on chat")
	assert_true(_perms.is_host_only("scene_sync"), "load_defaults should restore scene_sync host-only flag")
	assert_false(_perms.is_host_only("property"), "load_defaults should restore property non-host-only")
