# multiuser_editor_module_tests

<p align="center"><img src=".github/readme/card.png" width="100%" alt="Multi-user editor module tests for Blazium Engine"></p>

**Multi-user editor:** Several people edit the same project at once, with ghost cursors and per-user permissions.

Main classes: `MultiuserEditorDock`, `MultiuserEditorPermissions`, `MultiuserEditorGhostCursorOverlay`.

## Watch it run

<a href="https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-multiuser-editor-walkthrough.mp4"><img src=".github/readme/results.png" width="100%" alt="The Multi-user editor tests running on Blazium 0.9.83"></a>

Recorded on 2026-12-19 with the released Blazium 0.9.83 editor for Windows (Godot 4.8 line): **19 tests, 359 checks, none failing.** [Watch the walkthrough](https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-multiuser-editor-walkthrough.mp4) (28 s). It shows the test files, the code of one test and the real run, with nothing typed by hand.

Run the same tests yourself from this folder. The [Blazium CLI](https://blazium.app/download/cli) downloads the exact editor version and gives you its path, so you test on the same build as the recording:

```bash
blazium-cli install 0.9.83
"$(blazium-cli editors path 0.9.83)" --headless --editor --path . -s run_tests.gd
```

In PowerShell:

```powershell
blazium-cli install 0.9.83
& (blazium-cli editors path 0.9.83) --headless --editor --path . -s run_tests.gd
```

To try another build, install it by version number (`blazium-cli install <version>`) and pass that number to `editors path`. `blazium-cli editors` lists what you have installed.

`--editor` is needed because the module registers editor-only classes.

Read more: [Multi-user editor on the Blazium blog](https://blazium.app/news/multiuser-editor-module).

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
