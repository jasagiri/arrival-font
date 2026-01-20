## Option and Rejection types for ASIR documents
##
## Options represent possible future branches in a decision.
## Rejected options include rejection reasoning which creates arc defects.

import std/options as stdoptions

type
  Rejection* = object
    ## Why an option was rejected
    reason*: string       ## Rejection reason (creates arc defect)
    confidence*: float    ## 0.0-1.0, rejection strength

  Option* = object
    ## A possible future branch
    id*: string                     ## Unique within document
    label*: string                  ## Human-readable name
    selected*: bool                 ## True for chosen option (exactly one)
    confidence*: float              ## 0.0-1.0, affects line thickness
    rejection*: stdoptions.Option[Rejection]  ## Required if not selected

proc clamp(x, minVal, maxVal: float): float =
  ## Clamp value to range
  max(minVal, min(maxVal, x))

proc newRejection*(reason: string, confidence: float): Rejection =
  ## Create a new Rejection
  result = Rejection(
    reason: reason,
    confidence: clamp(confidence, 0.0, 1.0)
  )

proc newOption*(id, label: string, selected: bool, confidence: float = 0.5): Option =
  ## Create a new Option (for selected option)
  result = Option(
    id: id,
    label: label,
    selected: selected,
    confidence: clamp(confidence, 0.0, 1.0),
    rejection: stdoptions.none(Rejection)
  )

proc newRejectedOption*(id, label: string, confidence: float,
                        rejectionReason: string, rejectionConfidence: float): Option =
  ## Create a new rejected Option with rejection reason
  result = Option(
    id: id,
    label: label,
    selected: false,
    confidence: clamp(confidence, 0.0, 1.0),
    rejection: stdoptions.some(newRejection(rejectionReason, rejectionConfidence))
  )

proc isValid*(rejection: Rejection): bool =
  ## Validate a Rejection
  result = rejection.reason.len > 0 and
           rejection.confidence >= 0.0 and
           rejection.confidence <= 1.0

proc isValid*(opt: Option): bool =
  ## Validate an Option (returns bool, no error messages per Arrival philosophy)
  if opt.id.len == 0 or opt.label.len == 0:
    return false
  if opt.confidence < 0.0 or opt.confidence > 1.0:
    return false
  # Rejected options should have rejection reason
  if not opt.selected and opt.rejection.isNone:
    return false  # Soft validation - spec says "should have"
  if opt.rejection.isSome and not opt.rejection.get.isValid:
    return false
  result = true

proc `$`*(rejection: Rejection): string =
  ## String representation
  result = "Rejection(\"" & rejection.reason & "\", " & $rejection.confidence & ")"

proc `$`*(opt: Option): string =
  ## String representation
  result = "Option(" & opt.id & ", \"" & opt.label & "\", selected: " & $opt.selected & ")"
