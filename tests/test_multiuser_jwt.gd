extends AutoworkTest

const TEST_SECRET := "blazium_multiuser_jwt_test_secret_key_2026"


func _b64url(bytes: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(bytes).replace("+", "-").replace("/", "_").rstrip("=")


func _make_hs256_jwt(header: Dictionary, payload: Dictionary, secret: String = TEST_SECRET) -> String:
	var h_b64 := _b64url(JSON.stringify(header).to_utf8_buffer())
	var p_b64 := _b64url(JSON.stringify(payload).to_utf8_buffer())
	var signing_input := h_b64 + "." + p_b64
	var crypto := Crypto.new()
	var sig := crypto.hmac_digest(HashingContext.HASH_SHA256, secret.to_utf8_buffer(), signing_input.to_utf8_buffer())
	return signing_input + "." + _b64url(sig)


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func test_malformed_jwt_format_rejections() -> void:
	var cfg := {}
	var bad_tokens: Array[String] = [
		"",
		"short",
		"no_dots_at_all_12345678",
		"only.one_dot_here",
		"too.many.dots.here",
		"invalid+char.in.token12345",
		"invalid/char.in.token12345",
		"invalid=pad.in.token12345",
		"has space.in.token12345",
		"a".repeat(4100),
	]
	for tok in bad_tokens:
		var res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(tok, TEST_SECRET, cfg)
		assert_false(res.get("valid", true), "Malformed token should fail validation")
		assert_eq(res.get("reason", ""), "bad_format", "Malformed token should report bad_format")


func test_valid_hs256_roles_and_jti() -> void:
	var now := _now()
	for role in ["Viewer", "Editor", "Admin"]:
		var tok := _make_hs256_jwt(
			{"alg": "HS256", "typ": "JWT"},
			{"role": role, "iat": now, "exp": now + 300, "jti": "jti_" + role}
		)
		var res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(tok, TEST_SECRET, {})
		if skip_if(res.get("reason", "") == "no_jwt_singleton", "JWT singleton unavailable in this build"):
			return
		assert_true(res.get("valid", false), "Valid HS256 JWT for role '%s' should pass (reason=%s)" % [role, res.get("reason", "")])
		assert_eq(res.get("role", ""), role, "Extracted role should match '%s'" % role)
		assert_eq(res.get("jti", ""), "jti_" + role, "Extracted jti should match")


func test_algorithm_and_signature_rejections() -> void:
	var now := _now()
	var none_tok := _make_hs256_jwt({"alg": "none", "typ": "JWT"}, {"role": "Admin", "iat": now, "exp": now + 300})
	var none_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(none_tok, TEST_SECRET, {"algorithms_csv": "HS256"})
	if skip_if(none_res.get("reason", "") == "no_jwt_singleton", "JWT singleton unavailable in this build"):
		return
	assert_false(none_res.get("valid", true), "alg=none must be rejected")
	assert_string_starts_with(String(none_res.get("reason", "")), "bad_alg:", "alg=none should report bad_alg")

	var valid_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now, "exp": now + 300})
	var wrong_secret_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(valid_tok, "wrong_secret_key", {})
	assert_false(wrong_secret_res.get("valid", true), "Wrong secret must fail signature validation")
	assert_eq(wrong_secret_res.get("reason", ""), "bad_sig")

	# Tamper with payload segment while keeping original signature.
	var parts := valid_tok.split(".")
	var tampered_payload := _b64url(JSON.stringify({"role": "Admin", "iat": now, "exp": now + 300}).to_utf8_buffer())
	var tampered_tok := parts[0] + "." + tampered_payload + "." + parts[2]
	var tampered_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(tampered_tok, TEST_SECRET, {})
	assert_false(tampered_res.get("valid", true), "Tampered payload must fail signature validation")
	assert_eq(tampered_res.get("reason", ""), "bad_sig")


func test_timing_claims_exp_nbf_iat_and_max_age() -> void:
	var now := _now()

	# Expired token.
	var expired_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now - 600, "exp": now - 120})
	var exp_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(expired_tok, TEST_SECRET, {"leeway_sec": 10.0})
	if skip_if(exp_res.get("reason", "") == "no_jwt_singleton", "JWT singleton unavailable in this build"):
		return
	assert_false(exp_res.get("valid", true), "Expired token must fail")
	assert_eq(exp_res.get("reason", ""), "expired")

	# Expired within leeway succeeds.
	var leeway_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now - 30, "exp": now - 5})
	var leeway_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(leeway_tok, TEST_SECRET, {"leeway_sec": 30.0})
	assert_true(leeway_res.get("valid", false), "Token within leeway_sec should pass")

	# Future nbf.
	var nbf_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now, "nbf": now + 300, "exp": now + 600})
	var nbf_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(nbf_tok, TEST_SECRET, {"leeway_sec": 5.0})
	assert_false(nbf_res.get("valid", true), "Future nbf must fail")
	assert_eq(nbf_res.get("reason", ""), "not_yet_valid")

	# Missing iat.
	var no_iat_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "exp": now + 300})
	var no_iat_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(no_iat_tok, TEST_SECRET, {})
	assert_false(no_iat_res.get("valid", true), "Missing iat must fail")
	assert_eq(no_iat_res.get("reason", ""), "missing_iat")

	# Future iat.
	var future_iat_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now + 300, "exp": now + 600})
	var future_iat_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(future_iat_tok, TEST_SECRET, {"leeway_sec": 5.0})
	assert_false(future_iat_res.get("valid", true), "Future iat must fail")
	assert_eq(future_iat_res.get("reason", ""), "future_iat")

	# Token older than max_token_age_sec.
	var old_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now - 500, "exp": now + 300})
	var old_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(old_tok, TEST_SECRET, {"max_token_age_sec": 60, "leeway_sec": 5.0})
	assert_false(old_res.get("valid", true), "Token exceeding max_token_age_sec must fail")
	assert_eq(old_res.get("reason", ""), "too_old")


func test_issuer_audience_jti_and_role_claims() -> void:
	var now := _now()

	# Issuer checks.
	var no_iss_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now, "exp": now + 300})
	var no_iss_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(no_iss_tok, TEST_SECRET, {"expected_issuer": "blazium-auth"})
	if skip_if(no_iss_res.get("reason", "") == "no_jwt_singleton", "JWT singleton unavailable in this build"):
		return
	assert_false(no_iss_res.get("valid", true))
	assert_eq(no_iss_res.get("reason", ""), "bad_iss:missing")

	var wrong_iss_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now, "exp": now + 300, "iss": "other"})
	var wrong_iss_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(wrong_iss_tok, TEST_SECRET, {"expected_issuer": "blazium-auth"})
	assert_false(wrong_iss_res.get("valid", true))
	assert_eq(wrong_iss_res.get("reason", ""), "bad_iss")

	# Audience checks (string and array).
	var no_aud_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(no_iss_tok, TEST_SECRET, {"expected_audience": "editor-session"})
	assert_false(no_aud_res.get("valid", true))
	assert_eq(no_aud_res.get("reason", ""), "bad_aud:missing")

	var arr_aud_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now, "exp": now + 300, "iss": "blazium-auth", "aud": ["other", "editor-session"]})
	var arr_aud_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(arr_aud_tok, TEST_SECRET, {"expected_issuer": "blazium-auth", "expected_audience": "editor-session"})
	assert_true(arr_aud_res.get("valid", false), "Array audience containing expected_audience should pass")

	var bad_aud_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(arr_aud_tok, TEST_SECRET, {"expected_audience": "mismatch"})
	assert_false(bad_aud_res.get("valid", true))
	assert_eq(bad_aud_res.get("reason", ""), "bad_aud")

	# JTI checks.
	var missing_jti_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(no_iss_tok, TEST_SECRET, {"require_jti": true})
	assert_false(missing_jti_res.get("valid", true))
	assert_eq(missing_jti_res.get("reason", ""), "missing_jti")

	var long_jti_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "Editor", "iat": now, "exp": now + 300, "jti": "x".repeat(300)})
	var long_jti_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(long_jti_tok, TEST_SECRET, {})
	assert_false(long_jti_res.get("valid", true))
	assert_eq(long_jti_res.get("reason", ""), "bad_jti:too_long")

	# Role checks.
	var no_role_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"iat": now, "exp": now + 300})
	var no_role_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(no_role_tok, TEST_SECRET, {})
	assert_false(no_role_res.get("valid", true))
	assert_eq(no_role_res.get("reason", ""), "missing_role")

	var bad_role_tok := _make_hs256_jwt({"alg": "HS256", "typ": "JWT"}, {"role": "SuperAdmin", "iat": now, "exp": now + 300})
	var bad_role_res: Dictionary = MultiuserEditorPlugin.validate_jwt_static(bad_role_tok, TEST_SECRET, {})
	assert_false(bad_role_res.get("valid", true))
	assert_eq(bad_role_res.get("reason", ""), "bad_role")
