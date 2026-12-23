class_name ConsumerMarket
extends RefCounted
## Formules pures des produits grand public : attrait d'un assistant, prix
## juste, inscriptions et charge ; coût, prix juste et ventes d'un gadget.

## La qualité du modèle n'aide pas au-delà de ce multiple.
const MAX_QUALITY_FACTOR: float = 2.0
## Un gadget sans assistant (supprimé) devient une jolie brique : il se vend mal.
const ORPHAN_FACTOR: float = 0.2


# --- Assistants ---------------------------------------------------------------

static func assistant_appeal(settings: AssistantSettings, assistant: ConsumerAssistant) -> float:
	var persona: AssistantPersona = settings.find_persona(assistant.persona_id)
	var bonus: float = 0.0
	for skill_id: StringName in assistant.skills:
		var skill: AssistantSkill = settings.find_skill(skill_id)
		bonus += skill.appeal if skill != null else 0.0
	return (persona.appeal if persona != null else 1.0) * (1.0 + bonus)


## Messages par abonné, compétences comprises.
static func load_factor(settings: AssistantSettings, skills: Array[StringName]) -> float:
	var extra: float = 0.0
	for skill_id: StringName in skills:
		var skill: AssistantSkill = settings.find_skill(skill_id)
		extra += skill.load if skill != null else 0.0
	return 1.0 + extra


static func quality_factor(products: ProductSettings, quality: float) -> float:
	return minf(products.quality_factor(quality), MAX_QUALITY_FACTOR)


## Prix mensuel juste : la référence, selon la qualité et la moitié du bonus des compétences.
static func assistant_fair_cents(settings: AssistantSettings, products: ProductSettings,
		assistant: ConsumerAssistant, quality: float) -> float:
	var persona: AssistantPersona = settings.find_persona(assistant.persona_id)
	var appeal: float = assistant_appeal(settings, assistant) / (persona.appeal if persona != null else 1.0)
	return settings.reference_price_cents * quality_factor(products, quality) * (1.0 + 0.5 * (appeal - 1.0))


static func market_size(settings: AssistantSettings, tier_index: int) -> float:
	return settings.market_size * ProductMarket.tier_scale(tier_index, settings.tier_growth)


## Nouveaux abonnés du jour, avant ceux qu'apportent les gadgets.
static func signups(settings: AssistantSettings, products: ProductSettings, assistant: ConsumerAssistant,
		quality: float, company_appeal: float, tier_index: int) -> float:
	var room: float = maxf(0.0, 1.0 - assistant.users / market_size(settings, tier_index))
	var fair: float = assistant_fair_cents(settings, products, assistant, quality)
	return settings.base_signups * company_appeal * quality_factor(products, quality) \
			* assistant_appeal(settings, assistant) * ProductMarket.price_factor(assistant.price_cents, fair,
			settings.price_elasticity) * room * ProductMarket.tier_scale(tier_index, settings.tier_growth * 0.5)


static func slots(settings: AssistantSettings, assistant: ConsumerAssistant) -> int:
	return ProductMarket.slots_for(assistant.users * settings.messages_per_user * load_factor(settings, assistant.skills),
			settings.messages_per_slot)


# --- Gadgets ------------------------------------------------------------------

static func unit_cost_cents(settings: GadgetSettings, form_id: StringName, options: Array[StringName]) -> int:
	var form: GadgetForm = settings.find_form(form_id)
	var total: int = form.unit_cost_cents if form != null else 0
	for option_id: StringName in options:
		var option: GadgetOption = settings.find_option(option_id)
		total += option.cost_cents if option != null else 0
	return total


static func batch_cost_cents(settings: GadgetSettings, gadget: Gadget, units: int) -> int:
	return roundi(unit_cost_cents(settings, gadget.form_id, gadget.options) * units * GadgetSettings.volume_factor(units))


## Prix de base d'une forme et de ses options, avant la qualité de l'assistant.
static func base_price_cents(settings: GadgetSettings, form_id: StringName, options: Array[StringName]) -> int:
	var form: GadgetForm = settings.find_form(form_id)
	var total: int = form.reference_price_cents if form != null else 0
	for option_id: StringName in options:
		var option: GadgetOption = settings.find_option(option_id)
		total += option.price_cents if option != null else 0
	return total


static func gadget_appeal(settings: GadgetSettings, gadget: Gadget) -> float:
	var form: GadgetForm = settings.find_form(gadget.form_id)
	var bonus: float = 0.0
	for option_id: StringName in gadget.options:
		var option: GadgetOption = settings.find_option(option_id)
		bonus += option.appeal if option != null else 0.0
	return (form.appeal if form != null else 1.0) * (1.0 + bonus)


## Un gadget vaut ce que vaut l'assistant qui l'habite : de la moitié à une fois et demie.
static func gadget_fair_cents(settings: GadgetSettings, products: ProductSettings, gadget: Gadget,
		quality: float) -> float:
	return base_price_cents(settings, gadget.form_id, gadget.options) * (0.5 + 0.5 * minf(products.quality_factor(quality), 2.0))


## Acheteurs du jour (fractionnaires) pour ce gadget.
static func demand(settings: GadgetSettings, products: ProductSettings, gadget: Gadget, quality: float,
		company_appeal: float, tier_index: int, has_assistant: bool) -> float:
	var fair: float = gadget_fair_cents(settings, products, gadget, quality)
	var result: float = settings.base_demand * gadget_appeal(settings, gadget) * company_appeal \
			* quality_factor(products, quality) * ProductMarket.price_factor(gadget.price_cents, fair, settings.price_elasticity) \
			* ProductMarket.tier_scale(tier_index, settings.tier_growth)
	return result if has_assistant else result * ORPHAN_FACTOR
