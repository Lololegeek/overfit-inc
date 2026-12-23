class_name GadgetsPage
extends OsAppPage
## Page Bidule : l'atelier matériel où l'on conçoit de petits objets IA
## (breloque, broche, lunettes…) pour y loger son assistant, qu'on fait
## fabriquer par lots et qu'on vend au public.

const COLOR: Color = Color(0.48, 0.66, 1.0)

var _form: GadgetDesignForm


func refresh() -> void:
	if _form != null and _form.get_parent() == self:
		remove_child(_form)
	OsStyle.clear(self)
	var store: ConsumerStore = _session.company.store
	var stock: int = 0
	var revenue: int = 0
	for gadget: Gadget in store.gadgets:
		stock += gadget.stock
		revenue += gadget.last_revenue_cents
	var tiles: Array[Control] = [
		OsStyle.stat_tile("vendus", str(store.gadgets_sold()), COLOR),
		OsStyle.stat_tile("en stock", str(stock), OsStyle.TEXT),
		OsStyle.stat_tile("ventes d'hier", Money.format(revenue), OsStyle.SUCCESS),
	]
	add_child(OsStyle.app_hero(OsApps.BIDULE, "Des petits objets où vit votre assistant. Ils font des têtes, ils écoutent, ils se vendent. Surtout s'ils ont des oreilles.", tiles))
	if _form == null:
		_form = GadgetDesignForm.new()
		_form.bind(_session)
		_form.message.connect(func(text: String, is_error: bool) -> void: message.emit(text, is_error))
	add_child(_form)
	_form.rebuild()
	add_child(OsStyle.section("Vos gadgets (%d / %d)" % [store.gadgets.size(), _session.data.consumer.gadgets.max_designs]))
	if store.gadgets.is_empty():
		add_child(OsStyle.label("Aucun gadget. L'étagère des prototypes prend la poussière.", OsStyle.SIZE_SMALL, OsStyle.TEXT_MUTED))
	for gadget: Gadget in store.gadgets:
		add_child(GadgetCard.create(_session, gadget, func(text: String, is_error: bool) -> void: message.emit(text, is_error)))


func _exit_tree() -> void:
	if _form != null and _form.get_parent() == null:
		_form.free()
