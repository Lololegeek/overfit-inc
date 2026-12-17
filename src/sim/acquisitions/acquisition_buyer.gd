class_name AcquisitionBuyer
extends RefCounted
## Un géant qui veut racheter Overfit Inc. (data/acquisitions.json) : son mail
## d'offre, ses réponses et le coefficient appliqué au prix.

var id: StringName
var name: String
var from_name: String
var from_address: String
var subject: String
## Corps du mail ; {price} et {share} sont remplacés par les montants.
var body: String
var accept_label: String
var accept_reply: String
var refuse_label: String
var refuse_reply: String
var price_multiplier: float = 1.0


static func from_dict(data: Dictionary, context: String, reader: DataReader) -> AcquisitionBuyer:
	var buyer: AcquisitionBuyer = AcquisitionBuyer.new()
	buyer.id = StringName(reader.read_string(data, "id", context))
	buyer.name = reader.read_string(data, "name", context)
	buyer.from_name = reader.read_string(data, "from_name", context)
	buyer.from_address = reader.read_string(data, "from_address", context)
	buyer.subject = reader.read_string(data, "subject", context)
	buyer.body = reader.read_string(data, "body", context)
	buyer.accept_label = reader.read_string(data, "accept_label", context)
	buyer.accept_reply = reader.read_string(data, "accept_reply", context)
	buyer.refuse_label = reader.read_string(data, "refuse_label", context)
	buyer.refuse_reply = reader.read_string(data, "refuse_reply", context)
	buyer.price_multiplier = reader.read_optional_float(data, "price_multiplier", context, 1.0, 0.01, 100.0)
	return buyer
