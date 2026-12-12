class_name GoalTracker
extends RefCounted
## Avancement de la campagne : les objectifs se valident dans l'ordre, chacun
## verse sa récompense et envoie son mail. Le dernier gagne la partie.

## Nombre d'objectifs validés (le prochain est `catalog.at(completed)`).
var completed: int = 0
var won: bool = false
## Jour de la victoire, ou -1.
var won_day: int = -1
## Faux dans certains tests pour que les récompenses ne faussent pas les comptes.
var enabled: bool = true


func current(catalog: GoalCatalog) -> GoalDef:
	return catalog.at(completed)


func is_done(index: int) -> bool:
	return index < completed


## Valide tous les objectifs atteints d'affilée. Renvoie ceux validés à l'instant.
func check(company: Company, day: int, tick: int) -> Array[GoalDef]:
	var done: Array[GoalDef] = []
	if not enabled:
		return done
	var catalog: GoalCatalog = company.data.goals
	var goal: GoalDef = current(catalog)
	while goal != null and goal.condition.is_met(company):
		completed += 1
		_reward(company, goal, tick)
		company.mailbox.add(MailWriter.goal_mail(goal, current(catalog), day))
		if goal.victory and not won:
			won = true
			won_day = day
		done.append(goal)
		goal = current(catalog)
	return done


func _reward(company: Company, goal: GoalDef, tick: int) -> void:
	if goal.reward_cash_cents > 0:
		company.ledger.credit(goal.reward_cash_cents, &"goal", "Objectif : %s" % goal.title, tick)
	if goal.reward_reputation > 0.0:
		company.reputation.change(goal.reward_reputation)


func to_dict() -> Dictionary:
	return {"completed": completed, "won": won, "won_day": won_day}


static func from_dict(data: Dictionary) -> GoalTracker:
	var tracker: GoalTracker = GoalTracker.new()
	tracker.completed = SaveRead.int_of(data, "completed")
	tracker.won = SaveRead.bool_of(data, "won")
	tracker.won_day = SaveRead.int_of(data, "won_day", -1)
	return tracker
