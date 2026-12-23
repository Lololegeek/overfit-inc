class_name ConsumerMail
extends RefCounted
## Mails qui accompagnent les débuts dans le grand public : la « lettre
## amicale » de Méga au premier assistant, et l'usine au premier gadget.


static func first_assistant(assistant_name: String, day: int) -> MailMessage:
	var body: String = "Bonjour,\n\nNous avons appris avec un immense plaisir le lancement de « %s ». Chez Méga, nous adorons la concurrence : elle nous donne des idées, et parfois des employés.\n\nNous tenions simplement à rappeler, en toute amitié, que Muze compte 800 millions d'utilisateurs, une breloque porte-clés en rupture de stock et 4 000 avocats qui s'ennuient.\n\nBonne chance, sincèrement. Enfin, presque sincèrement.\n\nLe service Relations Concurrentes de Méga\n\nP.-S. Si votre assistant cherche un emploi plus stable, notre porte est ouverte." % assistant_name
	return MailMessage.new("Méga · Muze", "amitie@mega.muze", "Bienvenue dans le grand public (amicalement)", body, day)


static func first_gadget(gadget_name: String, factory: String, day: int) -> MailMessage:
	var body: String = "Bonjour cher client,\n\nMerci pour le prototype « %s ». Il est très joli. Nous l'avons regardé longtemps. Nous avons beaucoup de questions mais nous ne les poserons pas.\n\nVous pouvez maintenant commander des lots depuis l'appli Bidule. Plus le lot est gros, moins chaque pièce coûte. Livraison en quelques jours, par bateau, par avion, ou par un cousin qui passe dans le coin.\n\nNos garanties : 100 %% des pièces sortent de l'usine. Environ 96 %% marchent. Les 4 %% restants ont du caractère.\n\nCordialement,\n%s, service clients\n\nP.-S. Les batteries XXL sentent un peu la brioche. C'est normal. Nous pensons." % [gadget_name, factory]
	return MailMessage.new(factory, "commandes@shenzou7.example", "Votre prototype est validé", body, day)
