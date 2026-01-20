## Commit system for Arrival Semantic IR
##
## The commit system implements the irreversibility mechanism that
## transforms Observations into immutable Fossils. This is the
## "point of no return" in the Arrival semantic system.
##
## Once an Observation is committed, it cannot be uncommitted.
## The commit process:
## 1. Validates against the ForbiddenSet
## 2. Consumes the Observation (sink semantics)
## 3. Produces an immutable Fossil
##
## Fossils are cryptographically sealed snapshots that cannot be modified.

import std/[times, hashes, strutils, random]
import ../observer/observation
import ../visual/sdf/field
import forbidden

# Initialize random seed
randomize()

type
  CommitError* = object of CatchableError
    ## Error raised when commit fails
    ## Indicates observation was in forbidden state

  FossilId* = distinct string
    ## Unique identifier for a Fossil

  Fossil* = ref object
    ## An immutable, committed observation
    ## Cannot be modified after creation
    id: FossilId
    snapshot: SDFField      ## Compressed SDF data
    createdAt: int64        ## Unix timestamp of creation
    checksum: Hash          ## Integrity checksum
    observerType: string    ## Type of observer that created it
    metadata: seq[(string, string)]  ## Arbitrary metadata

  CommitContext* = ref object
    ## Context for committing observations
    forbiddenSet: ForbiddenSet
    commitCount: int

# FossilId operations

proc `==`*(a, b: FossilId): bool {.borrow.}
proc `$`*(id: FossilId): string = string(id)

proc generateFossilId(): FossilId =
  ## Generate a unique fossil ID based on timestamp and random component
  let now = getTime().toUnix
  let randPart = rand(0xFFFFFFFF)
  FossilId("FOSSIL-" & $now & "-" & toHex(randPart, 8))

# Fossil operations

proc newFossil(sdf: SDFField, observerType: string): Fossil =
  ## Create a new Fossil from an SDF field
  ## Internal use only - Fossils are created through commit()
  let id = generateFossilId()
  let createdAt = getTime().toUnix

  # Calculate checksum from SDF data
  var checksum: Hash = 0
  for val in sdf.data:
    checksum = checksum !& hash(val)
  checksum = !$checksum

  result = Fossil(
    id: id,
    snapshot: sdf,
    createdAt: createdAt,
    checksum: checksum,
    observerType: observerType,
    metadata: @[]
  )

proc getId*(fossil: Fossil): FossilId =
  ## Get the fossil's unique ID
  fossil.id

proc getCreatedAt*(fossil: Fossil): int64 =
  ## Get the creation timestamp
  fossil.createdAt

proc getChecksum*(fossil: Fossil): Hash =
  ## Get the integrity checksum
  fossil.checksum

proc getSnapshot*(fossil: Fossil): SDFField =
  ## Get the SDF snapshot (read-only conceptually)
  ## Note: Nim doesn't have const return types, so caller must not modify
  fossil.snapshot

proc getObserverType*(fossil: Fossil): string =
  ## Get the observer type that created this fossil
  fossil.observerType

proc addMetadata*(fossil: Fossil, key, value: string) =
  ## Add metadata to the fossil
  ## Metadata can only be added, not modified or removed
  fossil.metadata.add((key, value))

proc getMetadata*(fossil: Fossil, key: string): string =
  ## Get metadata value by key
  for (k, v) in fossil.metadata:
    if k == key:
      return v
  ""

proc isValid*(fossil: Fossil): bool =
  ## Verify fossil integrity
  ## Recalculates checksum and compares with stored value
  var checksum: Hash = 0
  for val in fossil.snapshot.data:
    checksum = checksum !& hash(val)
  checksum = !$checksum

  result = checksum == fossil.checksum

proc width*(fossil: Fossil): int =
  ## Get the fossil width
  fossil.snapshot.width

proc height*(fossil: Fossil): int =
  ## Get the fossil height
  fossil.snapshot.height

proc `$`*(fossil: Fossil): string =
  ## String representation
  result = "Fossil(id: " & $fossil.id &
           ", created: " & $fossil.createdAt &
           ", valid: " & $fossil.isValid & ")"

# CommitContext operations

proc newCommitContext*(fs: ForbiddenSet = nil): CommitContext =
  ## Create a new commit context
  ## If forbiddenSet is nil, a standard set is used
  result = CommitContext(
    forbiddenSet: if fs != nil: fs else: newForbiddenSet(),
    commitCount: 0
  )

proc getForbiddenSet*(ctx: CommitContext): ForbiddenSet =
  ## Get the forbidden set
  ctx.forbiddenSet

proc getCommitCount*(ctx: CommitContext): int =
  ## Get the number of successful commits
  ctx.commitCount

# Commit operations

proc commit*(ctx: CommitContext, obs: sink Observation): Fossil =
  ## Commit an observation, producing an immutable Fossil
  ##
  ## This is the irreversibility mechanism. The observation is consumed
  ## (sink semantics) and cannot be reused after this call.
  ##
  ## Raises CommitError if:
  ## - Observation is already committed
  ## - Observation is in forbidden state
  ## - Observation violates any predicate in the ForbiddenSet

  # Check if already committed
  if obs.isCommitted:
    raise newException(CommitError, "Observation already committed")

  # Check if in forbidden state
  if obs.isForbidden:
    raise newException(CommitError, "Observation is in forbidden state")

  # Check against forbidden set for observation-level violations
  if ctx.forbiddenSet.violates(obs):
    raise newException(CommitError, "Observation violates safety constraints")

  # Mark observation as committed (consumed)
  var mutableObs = obs
  mutableObs.markCommitted()

  # Create the fossil
  result = newFossil(
    mutableObs.getSDF,
    $mutableObs.observer.observerType
  )

  # Increment commit count
  ctx.commitCount.inc

proc commitUnchecked*(obs: sink Observation): Fossil =
  ## Commit without ForbiddenSet checking
  ## Use with caution - bypasses safety constraints
  ##
  ## Primarily for testing or when safety has been verified externally

  if obs.isCommitted:
    raise newException(CommitError, "Observation already committed")

  var mutableObs = obs
  mutableObs.markCommitted()

  result = newFossil(
    mutableObs.getSDF,
    $mutableObs.observer.observerType
  )

# Re-export for convenience
export observation
