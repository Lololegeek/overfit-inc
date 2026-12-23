class_name MachineStats
extends RefCounted
## Mesures des objectifs et trophées sur les robots, les agents IA, les
## assistants vendus au public et les gadgets IA.


static func measure(company: Company, type: StringName) -> float:
	match type:
		GoalCondition.ROBOTS_BUILT:
			return company.robots.built_total
		GoalCondition.ROBOTS_WORKING:
			return company.robots.units_total()
		GoalCondition.ROBOTS_LOST:
			var lost: int = 0
			for line: RobotLine in company.robots.lines:
				lost += line.lost
			return lost
		GoalCondition.ROBOT_INCIDENTS:
			return company.robots.incidents_total
		GoalCondition.AGENTS:
			return company.agents.active_count()
		GoalCondition.YOLO_CARDS:
			return company.agents.agents.filter(func(agent: Agent) -> bool:
				return agent.active and agent.autonomy_id == &"yolo" and agent.tools.has(&"carte")).size()
		GoalCondition.AGENT_INCIDENTS:
			var total: int = 0
			for agent: Agent in company.agents.agents:
				total += agent.incidents
			return total
		GoalCondition.ASSISTANT_USERS:
			return company.store.subscribers()
		GoalCondition.GADGETS_SOLD:
			return company.store.gadgets_sold()
		GoalCondition.GADGET_DESIGNS:
			return company.store.next_gadget_id - 1
	return 0.0
