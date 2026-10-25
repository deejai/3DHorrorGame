extends RefCounted

class_name SignalRace

## Waits for whichever of several signals fires first:
##     var index = await SignalRace.first([ghost.arrived, ghost.search_finished])

signal won(index: int)

var done: bool = false

func _finish(index: int):
    if not done:
        done = true
        won.emit(index)

static func first(signals: Array) -> int:
    var race := SignalRace.new()
    for i in range(signals.size()):
        var sig: Signal = signals[i]
        # All raced signals take no arguments
        sig.connect(race._finish.bind(i), CONNECT_ONE_SHOT)
    return await race.won
