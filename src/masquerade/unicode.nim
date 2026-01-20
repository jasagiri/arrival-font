## Unicode handling for Arrival Semantic IR
##
## Maps fossils to Unicode codepoints in the Private Use Area (PUA).
## This allows fossils to be rendered as "characters" in font systems.

import std/[sets, tables]

# Utility for hex conversion (defined first to be available)
proc toHex(value: int32, digits: int): string =
  const hexChars = "0123456789ABCDEF"
  result = newString(digits)
  var v = value
  for i in countdown(digits - 1, 0):
    result[i] = hexChars[v and 0xF]
    v = v shr 4

type
  UnicodeRegistry* = ref object
    ## Manages Unicode codepoint assignments for fossils
    assigned: HashSet[int32]
    fossilToCodepoint: Table[string, int32]
    nextCodepoint: int32

const
  PUA_START* = 0xE000'i32   ## Start of Private Use Area
  PUA_END* = 0xF8FF'i32     ## End of Private Use Area
  PUA_SIZE* = PUA_END - PUA_START + 1

proc newUnicodeRegistry*(): UnicodeRegistry =
  ## Create a new Unicode registry
  result = UnicodeRegistry(
    assigned: initHashSet[int32](),
    fossilToCodepoint: initTable[string, int32](),
    nextCodepoint: PUA_START
  )

proc isInPUA*(codepoint: int32): bool =
  ## Check if codepoint is in the Private Use Area
  codepoint >= PUA_START and codepoint <= PUA_END

proc assignCodepoint*(registry: UnicodeRegistry, fossilId: string): int32 =
  ## Assign a unique codepoint to a fossil
  ## Returns the assigned codepoint
  ##
  ## If the fossil already has a codepoint, returns it.
  ## Otherwise assigns the next available codepoint in the PUA.

  # Check if already assigned
  if fossilId in registry.fossilToCodepoint:
    return registry.fossilToCodepoint[fossilId]

  # Find next available codepoint
  while registry.nextCodepoint <= PUA_END and
        registry.nextCodepoint in registry.assigned:
    registry.nextCodepoint.inc

  if registry.nextCodepoint > PUA_END:
    # PUA exhausted - this is an error condition
    # In practice, with 6400 slots, this is unlikely
    return -1

  # Assign the codepoint
  let codepoint = registry.nextCodepoint
  registry.assigned.incl(codepoint)
  registry.fossilToCodepoint[fossilId] = codepoint
  registry.nextCodepoint.inc

  result = codepoint

proc getCodepoint*(registry: UnicodeRegistry, fossilId: string): int32 =
  ## Get the codepoint assigned to a fossil
  ## Returns -1 if not assigned
  if fossilId in registry.fossilToCodepoint:
    registry.fossilToCodepoint[fossilId]
  else:
    -1

proc hasCodepoint*(registry: UnicodeRegistry, fossilId: string): bool =
  ## Check if a fossil has an assigned codepoint
  fossilId in registry.fossilToCodepoint

proc revokeCodepoint*(registry: UnicodeRegistry, fossilId: string): bool =
  ## Revoke a codepoint assignment (makes it available again)
  ## Returns true if the fossil had a codepoint
  if fossilId in registry.fossilToCodepoint:
    let codepoint = registry.fossilToCodepoint[fossilId]
    registry.assigned.excl(codepoint)
    registry.fossilToCodepoint.del(fossilId)
    true
  else:
    false

proc assignedCount*(registry: UnicodeRegistry): int =
  ## Get the number of assigned codepoints
  registry.assigned.len

proc availableCount*(registry: UnicodeRegistry): int =
  ## Get the number of available codepoints
  PUA_SIZE - registry.assigned.len

proc toUnicodeChar*(codepoint: int32): string =
  ## Convert a codepoint to a UTF-8 string
  if codepoint < 0:
    return ""

  if codepoint < 0x80:
    result = $char(codepoint)
  elif codepoint < 0x800:
    result = $char(0xC0 or (codepoint shr 6)) &
             $char(0x80 or (codepoint and 0x3F))
  elif codepoint < 0x10000:
    result = $char(0xE0 or (codepoint shr 12)) &
             $char(0x80 or ((codepoint shr 6) and 0x3F)) &
             $char(0x80 or (codepoint and 0x3F))
  else:
    result = $char(0xF0 or (codepoint shr 18)) &
             $char(0x80 or ((codepoint shr 12) and 0x3F)) &
             $char(0x80 or ((codepoint shr 6) and 0x3F)) &
             $char(0x80 or (codepoint and 0x3F))

proc toCodepointHex*(codepoint: int32): string =
  ## Convert codepoint to hex representation (e.g., "U+E000")
  if codepoint < 0:
    "U+????"
  else:
    "U+" & toHex(codepoint, 4)

proc `$`*(registry: UnicodeRegistry): string =
  ## String representation
  result = "UnicodeRegistry(assigned: " & $registry.assignedCount &
           ", available: " & $registry.availableCount & ")"
