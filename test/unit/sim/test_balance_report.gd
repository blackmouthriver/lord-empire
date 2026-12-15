extends GdUnitTestSuite
## Pruebas de BalanceReport: rango de la primera contratación y resumen en Markdown.


func test_first_hire_within_range() -> void:
	var report: BalanceReport = BalanceReport.new()
	assert_bool(report.is_first_hire_within(10.0, 25.0)).is_false()
	report.first_hire_minutes = 18.0
	assert_bool(report.is_first_hire_within(10.0, 25.0)).is_true()
	report.first_hire_minutes = 9.9
	assert_bool(report.is_first_hire_within(10.0, 25.0)).is_false()


func test_markdown_has_days_and_hire() -> void:
	var report: BalanceReport = BalanceReport.new()
	report.money_by_day = [1500.0, 2500.0]
	report.first_hire_minutes = 18.5
	report.first_hire_day = 1
	var text: String = report.to_markdown()
	assert_str(text).contains("minuto 18.5 de juego activo (día 1)")
	assert_str(text).contains("| 2 | $2.5K |")
	assert_str(BalanceReport.new().to_markdown()).contains("nunca")
