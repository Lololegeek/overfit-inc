class_name MachinePicker
extends RefCounted
## Liste déroulante des machines de l'entreprise (PC du garage et serveurs
## loués). L'identifiant de chaque machine est rangé dans les métadonnées.


static func build(company: Company, selected_id: StringName) -> OptionButton:
	var picker: OptionButton = OsStyle.option_button()
	var index: int = 0
	for deployment: Deployment in company.deployments():
		picker.add_item(label_of(deployment))
		picker.set_item_metadata(index, deployment.id)
		if deployment.id == selected_id:
			picker.select(index)
		index += 1
	if picker.selected < 0 and picker.item_count > 0:
		picker.select(0)
	return picker


static func selected_id(picker: OptionButton) -> StringName:
	if picker == null or picker.selected < 0:
		return Company.HOME_DEPLOYMENT
	return picker.get_item_metadata(picker.selected) as StringName


## Choix conservé s'il existe encore, sinon le PC du garage.
static func keep(company: Company, wanted: StringName) -> StringName:
	return wanted if company.find_deployment(wanted) != null else Company.HOME_DEPLOYMENT


static func label_of(deployment: Deployment) -> String:
	return "%s · %d × %s" % [deployment.name, deployment.gpu_count, deployment.gpu.name]
