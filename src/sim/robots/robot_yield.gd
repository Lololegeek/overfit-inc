class_name RobotYield
extends RefCounted
## Ce qu'un robot rapporte vraiment, tout compris : métier, cerveau, grade de la
## gamme, agences ouvertes et étages du Gratte-Cloud. L'atelier s'en sert pour
## payer, les écrans pour dire en combien de jours un robot se rembourse.

## Places du marché pour un métier, agences comprises.
static func market(company: Company, job: RobotJob) -> int:
	return maxi(1, roundi(job.market * company.robots.agencies.effect(company.data.robots, &"market")
			* company.tower.factor(company.data.tower, &"robot_market")))


## Part du travail réussie (les clients de certaines villes sont plus exigeants).
static func success(company: Company, job: RobotJob, quality: float) -> float:
	return job.success(quality - company.robots.agencies.effect(company.data.robots, &"quality"))


## Paie d'un robot par jour pour un travail parfait, avant entretien.
static func pay_cents(company: Company, job: RobotJob, rank: RobotRank) -> float:
	return job.pay_cents * rank.pay * company.robots.agencies.effect(company.data.robots, &"pay") \
			* company.tower.factor(company.data.tower, &"robot_pay")


static func upkeep_share(company: Company) -> float:
	return clampf(company.data.robots.upkeep_share + company.robots.agencies.effect(company.data.robots, &"upkeep"), 0.0, 0.9)


## Gain net par robot et par jour, tant que le marché a de la place.
static func net_cents(company: Company, job: RobotJob, quality: float, rank: RobotRank) -> int:
	return roundi(pay_cents(company, job, rank) * success(company, job, quality) * (1.0 - upkeep_share(company)))


## Prix d'un robot sorti de la chaîne.
static func price_cents(company: Company, chassis: RobotChassis) -> int:
	return roundi(chassis.price_cents * company.tower.factor(company.data.tower, &"robot_price"))


## Multiplicateur des bêtises d'une gamme (hors réussite et taille de la flotte).
static func incident_factor(company: Company, line: RobotLine) -> float:
	return RobotCareer.rank(company.data.robots, line).incidents * line.care * company.street.robot_factor() \
			* company.robots.agencies.effect(company.data.robots, &"incidents") \
			* company.tower.factor(company.data.tower, &"robot_incidents")


## Jours pour rembourser un robot (0 : il ne rapporte rien).
static func payback_days(company: Company, chassis: RobotChassis, job: RobotJob, quality: float, rank: RobotRank) -> int:
	var net: int = net_cents(company, job, quality, rank)
	return ceili(float(price_cents(company, chassis)) / net) if net > 0 else 0
