extends GdUnitTestSuite
## Pruebas de DriverContract: salario, aviso una vez, renuncia y pago atrasado.

const SALARY: float = 3600.0
const GRACE_S: float = 3600.0


func test_pays_salary_per_second_when_money_is_enough() -> void:
	var contract: DriverContract = DriverContract.new(SALARY, GRACE_S)
	var result: PayrollResult = contract.charge(1000.0, 10.0)
	assert_float(result.paid).is_equal_approx(10.0, 0.0001)
	assert_int(result.event).is_equal(PayrollResult.Event.NONE)
	assert_bool(contract.is_behind()).is_false()


func test_warns_once_when_money_is_short() -> void:
	var contract: DriverContract = DriverContract.new(SALARY, GRACE_S)
	assert_int(contract.charge(0.0, 1.0).event).is_equal(PayrollResult.Event.WARNED)
	assert_int(contract.charge(0.0, 1.0).event).is_equal(PayrollResult.Event.NONE)
	assert_bool(contract.is_behind()).is_true()
	assert_float(contract.debt).is_equal_approx(2.0, 0.0001)


func test_quits_after_grace_without_pay() -> void:
	var contract: DriverContract = DriverContract.new(SALARY, GRACE_S)
	contract.charge(0.0, GRACE_S - 1.0)
	assert_int(contract.charge(0.0, 0.5).event).is_equal(PayrollResult.Event.NONE)
	assert_int(contract.charge(0.0, 0.5).event).is_equal(PayrollResult.Event.QUIT)


func test_paying_late_clears_debt_and_warning() -> void:
	var contract: DriverContract = DriverContract.new(SALARY, GRACE_S)
	contract.charge(0.0, 100.0)
	var result: PayrollResult = contract.charge(500.0, 1.0)
	assert_float(result.paid).is_equal_approx(101.0, 0.0001)
	assert_float(contract.debt).is_equal(0.0)
	assert_bool(contract.is_behind()).is_false()
	assert_bool(contract.warned).is_false()
	# Si vuelve a faltar, avisa de nuevo.
	assert_int(contract.charge(0.0, 1.0).event).is_equal(PayrollResult.Event.WARNED)
