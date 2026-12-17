# multiuser_editor_module_tests

Autowork test suite for the Blazium `multiuser_editor` module.

## Supported Engine Branches

- blazium-dev, blazium_4.8

## Coverage

| Test File | Covered Classes | Key Areas Tested |
| --- | --- | --- |
| `tests/test_multiuser_permissions.gd` | `MultiuserEditorPermissions` | `ROLE_NONE`/`ROLE_VIEWER`/`ROLE_EDITOR`/`ROLE_ADMIN` enum constants, `role_from_string` / `role_to_string` (including lowercase and legacy `Host` aliases), `load_defaults` three-tier matrix, `is_known_action`, `is_host_only`, `get_action_mask`, `can_perform` / `can_perform_mask`, `apply_overrides` (wildcards, `@host_only`, `@any` widening guard via `set_allow_widen_host_only` / `get_allow_widen_host_only`) |
| `tests/test_multiuser_jwt.gd` | `MultiuserEditorPlugin` (`validate_jwt_static`) | Malformed format checks, valid HS256 JWTs for `Viewer`/`Editor`/`Admin` + `jti` extraction, `alg=none` & wrong/tampered signature rejection, `exp`/`nbf`/`iat`/`leeway_sec`/`max_token_age_sec` timing validation, `expected_issuer`, string & array `expected_audience`, `require_jti` & `jti` length cap, missing/invalid `role` claim |
| `tests/test_multiuser_session_lifecycle.gd` | `MultiuserEditorPlugin` | Initial peer ID/status/role state, `can_host_sessions`, `get_recent_security_events_snapshot`, port/host/password input validation, localhost `host_session` / `stop_session` lifecycle, loopback host + client `join_session`, checkpoints (`create_checkpoint`, `load_checkpoint`), offline utility method safety |
| `tests/test_multiuser_ui_classes.gd` | `MultiuserEditorDock`, `MultiuserEditorGhostCursorOverlay`, `MultiuserEditorSettingsInspectorPlugin`, `MultiuserEditorSettingsUI` | Class registration, inheritance hierarchy (`VBoxContainer`, `Control`, `EditorInspectorPlugin`, `MarginContainer`), clean headless instantiation and teardown |

## Running Locally

```bash
blazium --headless --editor --path . -s run_tests.gd
```

With JUnit output:

```bash
blazium --headless --editor --path . -s run_tests.gd --aw-junit=results/junit.xml
```
