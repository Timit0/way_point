extends Node

#Wp signals
signal _something_reach_point(who: Node, point: Wp)

#WpRoute signals
signal _somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)

signal _lap_done(who: Node, route: WpRoute)
signal _lap_canceled(who: Node, route: WpRoute, at: Wp)
