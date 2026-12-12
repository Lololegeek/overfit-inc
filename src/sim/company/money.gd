class_name Money
extends RefCounted
## Formatage des montants en centimes, à la française : « 1 234,50 € ».


static func format(cents: int) -> String:
	var negative: bool = cents < 0
	var absolute: int = absi(cents)
	@warning_ignore("integer_division")
	var euros: int = absolute / EconomySettings.CENTS_PER_EURO
	var rest: int = absolute % EconomySettings.CENTS_PER_EURO
	var digits: String = str(euros)
	var grouped: String = ""
	while digits.length() > 3:
		grouped = " " + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	grouped = digits + grouped
	var text: String = grouped if rest == 0 else "%s,%02d" % [grouped, rest]
	return ("-" if negative else "") + text + " €"


## Montant signé pour un bilan : « +120 € » ou « -15 € ».
static func format_signed(cents: int) -> String:
	return ("+" if cents > 0 else "") + format(cents)
