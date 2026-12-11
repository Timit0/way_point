# SIGNALS

You can easily connect a signal via the inspector or the WayPointSignalSingleton (autoload)

## Wp SIGNALS <img src="../addons/way_point/icon/wp.svg" width="24" align="center">
- ```signal _something_reach_point(who: Node, point: Wp)```

## WpRoute SIGNALS <img src="../addons/way_point/icon/wp_route.svg" width="24" align="center">
- ```signal _somebody_valid_reach_point(who: Node, route: WpRoute, point: Wp)```
- ```signal _lap_done(who: Node, route: WpRoute)```
- ```signal _lap_canceled(who: Node, route: WpRoute, at: Wp)```
