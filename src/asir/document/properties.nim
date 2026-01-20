## Properties type for ASIR documents
##
## Properties are auxiliary attributes for quality and rendering hints.

type
  Properties* = object
    ## Auxiliary attributes
    risk*: float            ## 0.0-1.0
    technicalDebt*: float   ## 0.0-1.0
    confidence*: float      ## 0.0-1.0, overall confidence

proc clamp(x, minVal, maxVal: float): float =
  ## Clamp value to range
  max(minVal, min(maxVal, x))

proc newProperties*(): Properties =
  ## Create default Properties
  result = Properties(
    risk: 0.0,
    technicalDebt: 0.0,
    confidence: 0.5
  )

proc newProperties*(risk, technicalDebt, confidence: float): Properties =
  ## Create Properties with all fields
  result = Properties(
    risk: clamp(risk, 0.0, 1.0),
    technicalDebt: clamp(technicalDebt, 0.0, 1.0),
    confidence: clamp(confidence, 0.0, 1.0)
  )

proc isValid*(props: Properties): bool =
  ## Validate Properties (returns bool, no error messages per Arrival philosophy)
  result = props.risk >= 0.0 and props.risk <= 1.0 and
           props.technicalDebt >= 0.0 and props.technicalDebt <= 1.0 and
           props.confidence >= 0.0 and props.confidence <= 1.0

proc `$`*(props: Properties): string =
  ## String representation
  result = "Properties(risk: " & $props.risk &
           ", debt: " & $props.technicalDebt &
           ", confidence: " & $props.confidence & ")"
