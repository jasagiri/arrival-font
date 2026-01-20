## Observation type for Arrival Semantic IR
##
## An Observation is the result of applying an ObserverLens to a MeaningField.
## It contains an SDF representation and metadata about the observation.

import std/times
import state
import ../visual/sdf/field

type
  Time* = distinct float
    ## Non-linear time parameter for observation
    ## In Arrival semantics, time is not strictly linear -
    ## future can affect present in meaning fields

  Observation* = object
    ## The result of applying lens to meaning field
    sdf*: SDFField              ## Signed Distance Field representation
    timestamp*: int64           ## When observation was made
    observer*: ObserverState    ## State at observation time
    committed: bool             ## Whether committed (internal)
    forbidden: bool             ## Whether in forbidden state

# Time operations
# Note: Arrival time is non-linear, but basic arithmetic still applies
# The "non-linear" aspect is in how time affects meaning, not in the math

proc initTime*(t: float): Time =
  ## Create a Time value
  Time(t)

proc `+`*(a, b: Time): Time =
  ## Time addition
  Time(float(a) + float(b))

proc `-`*(a, b: Time): Time =
  ## Time subtraction
  Time(float(a) - float(b))

proc `*`*(a: Time, s: float): Time =
  ## Time scaling
  Time(float(a) * s)

proc `<`*(a, b: Time): bool =
  ## Time comparison
  float(a) < float(b)

proc `<=`*(a, b: Time): bool =
  ## Time comparison
  float(a) <= float(b)

proc `==`*(a, b: Time): bool =
  ## Time equality
  float(a) == float(b)

proc toFloat*(t: Time): float =
  ## Convert Time to float
  float(t)

proc `$`*(t: Time): string =
  ## String representation
  "Time(" & $float(t) & ")"

# Observation operations

proc newObservation*(sdf: SDFField, observer: ObserverState): Observation =
  ## Create a new observation
  result = Observation(
    sdf: sdf,
    timestamp: getTime().toUnix,
    observer: observer,
    committed: false,
    forbidden: false
  )

proc getSDF*(obs: Observation): SDFField =
  ## Get the SDF representation of observation
  obs.sdf

proc isCommitted*(obs: Observation): bool =
  ## Check if observation has been committed
  obs.committed

proc markCommitted*(obs: var Observation) =
  ## Mark observation as committed (internal use only)
  obs.committed = true

proc isValid*(obs: Observation): bool =
  ## Check if observation is in valid (non-forbidden) state
  ## This is a basic check - full validation requires ForbiddenSet
  not obs.forbidden and not obs.committed

proc markForbidden*(obs: var Observation) =
  ## Mark observation as forbidden (internal use only)
  obs.forbidden = true

proc isForbidden*(obs: Observation): bool =
  ## Check if observation is in forbidden state
  obs.forbidden

proc width*(obs: Observation): int =
  ## Get observation width
  obs.sdf.width

proc height*(obs: Observation): int =
  ## Get observation height
  obs.sdf.height

proc sample*(obs: Observation, p: Vec2): float =
  ## Sample the observation SDF at a point
  obs.sdf.sample(p)

proc `$`*(obs: Observation): string =
  ## String representation
  result = "Observation(size: " & $obs.sdf.width & "x" & $obs.sdf.height &
           ", observer: " & $obs.observer.observerType &
           ", committed: " & $obs.committed & ")"
