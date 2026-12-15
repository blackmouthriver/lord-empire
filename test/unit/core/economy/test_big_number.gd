extends GdUnitTestSuite
## Pruebas de BigNumber: normalización, operaciones, comparación y formato corto.


func test_normalizes_mantissa_between_one_and_ten() -> void:
	var number: BigNumber = BigNumber.from_float(12345.0)
	assert_float(number.mantissa).is_equal_approx(1.2345, 0.000001)
	assert_int(number.exponent).is_equal(4)


func test_zero_is_zero() -> void:
	assert_bool(BigNumber.zero().is_zero()).is_true()
	assert_bool(BigNumber.from_float(0.0).is_zero()).is_true()


func test_add_numbers_with_different_exponents() -> void:
	var total: BigNumber = BigNumber.from_float(1500.0).add(BigNumber.from_float(250.0))
	assert_float(total.to_float()).is_equal_approx(1750.0, 0.0001)


func test_add_tiny_number_to_huge_number_keeps_huge_number() -> void:
	var huge: BigNumber = BigNumber.new(1.0, 100)
	var total: BigNumber = huge.add(BigNumber.from_float(5.0))
	assert_int(total.exponent).is_equal(100)
	assert_float(total.mantissa).is_equal_approx(1.0, 0.000001)


func test_handles_values_beyond_64_bit_integers() -> void:
	var a: BigNumber = BigNumber.new(9.0, 30)
	var b: BigNumber = BigNumber.new(2.0, 30)
	var total: BigNumber = a.add(b)
	assert_int(total.exponent).is_equal(31)
	assert_float(total.mantissa).is_equal_approx(1.1, 0.000001)


func test_subtract_can_reach_zero() -> void:
	var result: BigNumber = BigNumber.from_float(500.0).subtract(BigNumber.from_float(500.0))
	assert_bool(result.is_zero()).is_true()


func test_multiply_adds_exponents() -> void:
	var result: BigNumber = BigNumber.new(2.0, 10).multiply(BigNumber.new(3.0, 5))
	assert_float(result.mantissa).is_equal_approx(6.0, 0.000001)
	assert_int(result.exponent).is_equal(15)


func test_compare() -> void:
	var small: BigNumber = BigNumber.from_float(999.0)
	var big: BigNumber = BigNumber.new(1.0, 3)
	assert_int(small.compare(big)).is_equal(-1)
	assert_int(big.compare(small)).is_equal(1)
	assert_int(big.compare(BigNumber.from_float(1000.0))).is_equal(0)


func test_operations_do_not_modify_original() -> void:
	var original: BigNumber = BigNumber.from_float(100.0)
	original.add(BigNumber.from_float(50.0))
	assert_float(original.to_float()).is_equal_approx(100.0, 0.0001)


func test_short_string_formats() -> void:
	assert_str(BigNumber.zero().to_short_string()).is_equal("0")
	assert_str(BigNumber.from_float(950.0).to_short_string()).is_equal("950")
	assert_str(BigNumber.from_float(1500.0).to_short_string()).is_equal("1.5K")
	assert_str(BigNumber.from_float(23_400_000.0).to_short_string()).is_equal("23.4M")
	assert_str(BigNumber.from_float(250_000.0).to_short_string()).is_equal("250K")
	assert_str(BigNumber.new(1.0, 12).to_short_string()).is_equal("1T")
	assert_str(BigNumber.new(1.2, 15).to_short_string()).is_equal("1.2aa")
	assert_str(BigNumber.new(1.0, 18).to_short_string()).is_equal("1ab")
	assert_str(BigNumber.from_float(-1500.0).to_short_string()).is_equal("-1.5K")


func test_short_string_rounds_up_to_next_suffix() -> void:
	assert_str(BigNumber.from_float(999_960.0).to_short_string()).is_equal("1M")


func test_dict_round_trip() -> void:
	var original: BigNumber = BigNumber.new(4.56, 42)
	var copy: BigNumber = BigNumber.from_dict(original.to_dict())
	assert_int(copy.compare(original)).is_equal(0)


func test_short_string_after_subtract_has_no_rounding_error() -> void:
	var left: BigNumber = BigNumber.from_float(2650.0).subtract(BigNumber.from_float(2500.0))
	assert_str(left.to_short_string()).is_equal("150")
	assert_str(BigNumber.from_float(99.9).to_short_string()).is_equal("99")
