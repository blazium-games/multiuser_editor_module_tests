extends AutoworkTest

var _plugin: Object = null
var _client_plugin: Object = null
var _created_data_dir: bool = false


func _ensure_project_data_dir() -> void:
	var data_dir := ProjectSettings.globalize_path("res://.godot")
	if not DirAccess.dir_exists_absolute(data_dir):
		DirAccess.make_dir_recursive_absolute(data_dir)
		_created_data_dir = true


func _before_each() -> void:
	_ensure_project_data_dir()
	_plugin = ClassDB.instantiate("MultiuserEditorPlugin")
	assert_not_null(_plugin, "MultiuserEditorPlugin should instantiate")


func _after_each() -> void:
	if _client_plugin != null and is_instance_valid(_client_plugin):
		_client_plugin.stop_session()
		_client_plugin.free()
		_client_plugin = null
	if _plugin != null and is_instance_valid(_plugin):
		_plugin.stop_session()
		_plugin.free()
		_plugin = null


func test_initial_plugin_state() -> void:
	assert_true(ClassDB.class_exists("MultiuserEditorPlugin"), "MultiuserEditorPlugin should be registered")
	assert_true(ClassDB.is_parent_class("MultiuserEditorPlugin", "EditorPlugin"), "Should inherit EditorPlugin")

	var peer_id: String = _plugin.get_local_peer_id()
	assert_string_starts_with(peer_id, "peer_", "Local peer ID should start with 'peer_'")
	assert_eq(peer_id.length(), 13, "Local peer ID should be 'peer_' + 8 hex chars")

	assert_true(_plugin.can_host_sessions(), "Desktop editor builds should allow hosting sessions")
	assert_eq(_plugin.get_status_text(), "Offline", "Initial status text should be 'Offline'")
	assert_false(_plugin.is_session_connected(), "Initial session should not be connected")
	assert_false(_plugin.is_local_admin(), "Initial local role should not be Admin")

	var events: Array = _plugin.get_recent_security_events_snapshot(32)
	assert_typeof(events, TYPE_ARRAY, "get_recent_security_events_snapshot should return an Array")


func test_invalid_host_and_join_arguments_refused() -> void:
	# Out-of-range host ports.
	for bad_port in [-1, 0, 80, 1023, 65536, 99999]:
		_plugin.host_session(bad_port, "pw")
		assert_eq(_plugin.get_status_text(), "Offline", "Out-of-range host port %d must be refused" % bad_port)
		assert_false(_plugin.is_session_connected(), "Must remain disconnected after refused port %d" % bad_port)

	# Out-of-range join ports.
	for bad_port in [0, 1023, 65536]:
		_plugin.join_session("127.0.0.1", bad_port, "pw")
		assert_eq(_plugin.get_status_text(), "Offline", "Out-of-range join port %d must be refused" % bad_port)

	# Empty or oversized host.
	_plugin.join_session("", 7654, "pw")
	assert_eq(_plugin.get_status_text(), "Offline", "Empty host must be refused")

	_plugin.join_session("a".repeat(254), 7654, "pw")
	assert_eq(_plugin.get_status_text(), "Offline", "Host > 253 chars must be refused")

	# Oversized password (> default 1024 cap).
	_plugin.join_session("127.0.0.1", 7654, "p".repeat(1200))
	assert_eq(_plugin.get_status_text(), "Offline", "Oversized password must be refused")


func test_host_and_stop_session_lifecycle() -> void:
	var port := 47654
	_plugin.host_session(port, "test_host_secret")

	assert_eq(_plugin.get_status_text(), "Hosting", "Status should become 'Hosting' after host_session")
	assert_true(_plugin.is_session_connected(), "Host session should report connected")
	assert_true(_plugin.is_local_admin(), "Host should have Admin role")

	_plugin.stop_session()
	assert_eq(_plugin.get_status_text(), "Offline", "Status should return to 'Offline' after stop_session")
	assert_false(_plugin.is_session_connected(), "Stopped session should report disconnected")

	# Double stop_session is a safe no-op.
	_plugin.stop_session()
	assert_eq(_plugin.get_status_text(), "Offline")


func test_loopback_host_and_client_join_lifecycle() -> void:
	var port := 47655
	_plugin.host_session(port, "loopback_secret")
	assert_eq(_plugin.get_status_text(), "Hosting", "Host should be listening on loopback port")

	_client_plugin = ClassDB.instantiate("MultiuserEditorPlugin")
	assert_not_null(_client_plugin)
	_client_plugin.join_session("127.0.0.1", port, "loopback_secret")
	assert_eq(_client_plugin.get_status_text(), "Joined", "Client status should enter 'Joined' mode")
	# Authentication handshake has not run yet, so is_session_connected must be false.
	assert_false(_client_plugin.is_session_connected(), "Client must not report authenticated before handshake")
	assert_false(_client_plugin.is_local_admin(), "Client default role should not be Admin")

	_client_plugin.stop_session()
	assert_eq(_client_plugin.get_status_text(), "Offline", "Client should return to 'Offline' after stop_session")
	_plugin.stop_session()
	assert_eq(_plugin.get_status_text(), "Offline", "Host should return to 'Offline' after stop_session")


func test_offline_and_host_utility_methods_are_safe() -> void:
	# Safe no-op calls while offline.
	_plugin.send_chat("offline hello")
	_plugin.kick_peer("peer_00000000")
	_plugin.toggle_follow_peer("peer_00000000")
	_plugin.toggle_follow_peer("peer_00000000")
	_plugin.jump_to_peer("peer_00000000")
	_plugin.request_magic_repair()
	_plugin.trigger_autowork()
	_plugin.reload_access_list()

	# Checkpoints: create and load valid + out-of-range indices.
	_plugin.create_checkpoint("initial_snapshot")
	_plugin.load_checkpoint(-1)
	_plugin.load_checkpoint(999)
	_plugin.load_checkpoint(0)

	pass_test("Utility and checkpoint methods completed safely without errors")
