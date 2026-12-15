extends GdUnitTestSuite
## Pruebas de Challenge: avance con tope, avance que nunca baja y guardado.


func _challenge(target: int) -> Challenge:
	var spec: ChallengeSpec = ChallengeSpec.new()
	spec.id = "trips"
	return Challenge.new(spec, target)


func test_add_until_done() -> void:
	var challenge: Challenge = _challenge(3)
	assert_bool(challenge.add(2)).is_true()
	assert_bool(challenge.is_done()).is_false()
	assert_bool(challenge.add(5)).is_true()
	assert_int(challenge.progress).is_equal(3)
	assert_bool(challenge.is_done()).is_true()
	assert_bool(challenge.add(1)).is_false()


func test_set_at_least_never_goes_down() -> void:
	var challenge: Challenge = _challenge(5)
	assert_bool(challenge.set_at_least(3)).is_true()
	assert_bool(challenge.set_at_least(-2)).is_false()
	assert_int(challenge.progress).is_equal(3)


func test_target_is_at_least_one_and_to_dict() -> void:
	var challenge: Challenge = _challenge(0)
	assert_int(challenge.target).is_equal(1)
	challenge.add(1)
	challenge.claimed = true
	assert_dict(challenge.to_dict()).is_equal(
		{"id": "trips", "target": 1, "progress": 1, "claimed": true}
	)
