## Context type for ASIR documents
##
## Context captures the world state at decision time, including
## constraints, assumptions, and uncertainty level.

type
  Context* = object
    ## The world state at decision time
    constraints*: seq[string]   ## External limitations
    assumptions*: seq[string]   ## Underlying premises
    uncertainty*: float         ## 0.0-1.0, affects visual noise

proc newContext*(uncertainty: float): Context =
  ## Create a new Context with just uncertainty
  result = Context(
    constraints: @[],
    assumptions: @[],
    uncertainty: clamp(uncertainty, 0.0, 1.0)
  )

proc newContext*(constraints, assumptions: seq[string], uncertainty: float): Context =
  ## Create a new Context with all fields
  result = Context(
    constraints: constraints,
    assumptions: assumptions,
    uncertainty: clamp(uncertainty, 0.0, 1.0)
  )

proc clamp(x, minVal, maxVal: float): float =
  ## Clamp value to range
  max(minVal, min(maxVal, x))

proc addConstraint*(ctx: var Context, constraint: string) =
  ## Add a constraint to the context
  ctx.constraints.add(constraint)

proc addAssumption*(ctx: var Context, assumption: string) =
  ## Add an assumption to the context
  ctx.assumptions.add(assumption)

proc isValid*(ctx: Context): bool =
  ## Validate a Context (returns bool, no error messages per Arrival philosophy)
  result = ctx.uncertainty >= 0.0 and ctx.uncertainty <= 1.0

proc `$`*(ctx: Context): string =
  ## String representation
  result = "Context(constraints: " & $ctx.constraints.len &
           ", assumptions: " & $ctx.assumptions.len &
           ", uncertainty: " & $ctx.uncertainty & ")"
