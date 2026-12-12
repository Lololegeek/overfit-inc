extends GutTest


func test_format_groups_thousands_and_hides_zero_cents() -> void:
	assert_eq(Money.format(150_000), "1 500 €")
	assert_eq(Money.format(123_456_789), "1 234 567,89 €")
	assert_eq(Money.format(5), "0,05 €")
	assert_eq(Money.format(-1_550), "-15,50 €")


func test_format_signed() -> void:
	assert_eq(Money.format_signed(2_000), "+20 €")
	assert_eq(Money.format_signed(-2_000), "-20 €")
	assert_eq(Money.format_signed(0), "0 €")
