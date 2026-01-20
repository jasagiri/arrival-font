## Decision and Intent types for ASIR documents
##
## The Decision is the core of an ASIR document - what is being decided.
## Intent captures the purpose and strength of the decision.

type
  Intent* = object
    ## Purpose and strength of a decision
    summary*: string    ## Describes the overall decision shape
    strength*: float    ## 0.0-1.0, affects visual stability

  Decision* = object
    ## The core decision being represented
    id*: string         ## Unique identifier (e.g., "ADR-042")
    intent*: Intent     ## Purpose and strength

proc newIntent*(summary: string, strength: float): Intent =
  ## Create a new Intent
  result = Intent(
    summary: summary,
    strength: clamp(strength, 0.0, 1.0)
  )

proc newDecision*(id: string, summary: string, strength: float): Decision =
  ## Create a new Decision with intent
  result = Decision(
    id: id,
    intent: newIntent(summary, strength)
  )

proc newDecision*(id: string, intent: Intent): Decision =
  ## Create a new Decision with existing intent
  result = Decision(
    id: id,
    intent: intent
  )

proc clamp(x, minVal, maxVal: float): float =
  ## Clamp value to range
  max(minVal, min(maxVal, x))

proc isValid*(intent: Intent): bool =
  ## Validate an Intent (returns bool, no error messages per Arrival philosophy)
  result = intent.summary.len > 0 and
           intent.strength >= 0.0 and
           intent.strength <= 1.0

proc isValid*(decision: Decision): bool =
  ## Validate a Decision (returns bool, no error messages per Arrival philosophy)
  result = decision.id.len > 0 and
           decision.intent.isValid()

proc `$`*(intent: Intent): string =
  ## String representation
  result = "Intent(\"" & intent.summary & "\", " & $intent.strength & ")"

proc `$`*(decision: Decision): string =
  ## String representation
  result = "Decision(" & decision.id & ", " & $decision.intent & ")"
