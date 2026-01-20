## Effects type for ASIR documents
##
## Effects capture the impact on the future, including time horizon,
## affected scope, and reversibility level.

type
  Horizon* = enum
    ## Time horizon (affects visual radius)
    hShort = "short"
    hMid = "mid"
    hLong = "long"

  Reversibility* = enum
    ## Reversibility level (affects visual bleed)
    rHigh = "high"
    rMid = "mid"
    rLow = "low"

  Effects* = object
    ## Impact on the future
    horizon*: Horizon           ## Time horizon
    scope*: seq[string]         ## Areas affected
    reversibility*: Reversibility  ## Reversibility level

proc newEffects*(horizon: Horizon, reversibility: Reversibility): Effects =
  ## Create new Effects with required fields
  result = Effects(
    horizon: horizon,
    scope: @[],
    reversibility: reversibility
  )

proc newEffects*(horizon: Horizon, scope: seq[string], reversibility: Reversibility): Effects =
  ## Create new Effects with all fields
  result = Effects(
    horizon: horizon,
    scope: scope,
    reversibility: reversibility
  )

proc addScope*(effects: var Effects, area: string) =
  ## Add an area to the scope
  effects.scope.add(area)

proc toRadius*(horizon: Horizon): float =
  ## Convert horizon to visual radius
  case horizon
  of hShort: 50.0
  of hMid: 100.0
  of hLong: 200.0

proc toBleed*(reversibility: Reversibility): float =
  ## Convert reversibility to visual bleed amount
  case reversibility
  of rHigh: 0.0
  of rMid: 0.3
  of rLow: 0.7

proc isValid*(effects: Effects): bool =
  ## Validate Effects (returns bool, no error messages per Arrival philosophy)
  # Enums are always valid in Nim, so just return true
  result = true

proc `$`*(effects: Effects): string =
  ## String representation
  result = "Effects(horizon: " & $effects.horizon &
           ", scope: " & $effects.scope.len &
           ", reversibility: " & $effects.reversibility & ")"

proc toLowerAscii(s: string): string =
  ## Convert string to lowercase
  result = ""
  for c in s:
    if c >= 'A' and c <= 'Z':
      result.add(chr(ord(c) + 32))
    else:
      result.add(c)

proc parseHorizon*(s: string): Horizon =
  ## Parse horizon from string
  case s.toLowerAscii
  of "short": hShort
  of "mid": hMid
  of "long": hLong
  else: hMid  # Default

proc parseReversibility*(s: string): Reversibility =
  ## Parse reversibility from string
  case s.toLowerAscii
  of "high": rHigh
  of "mid": rMid
  of "low": rLow
  else: rMid  # Default
