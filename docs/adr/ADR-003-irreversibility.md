# ADR-003: Irreversibility Implementation

## Status

Accepted

## Context

The Arrival semantic system requires a mechanism to enforce irreversibility - once a decision is committed, it cannot be uncommitted. This mirrors the real-world nature of consequential decisions and is central to the Arrival philosophy.

We needed to decide:
1. How to enforce that committed observations cannot be reused
2. How to represent the committed state (Fossil)
3. How to integrate with the safety system (ForbiddenSet)
4. Whether to use Nim's type system to enforce ownership semantics

## Decision

### 1. Sink Semantics for Commit

We use Nim's `sink` parameter modifier to enforce consumption semantics:

```nim
proc commit*(ctx: CommitContext, obs: sink Observation): Fossil
```

The `sink` modifier indicates that ownership of the observation is transferred to the commit function. While Nim doesn't strictly enforce this (unlike Rust's ownership), it:
- Documents the intent clearly
- Enables compiler optimizations
- Follows the Arrival philosophy of explicit irreversibility

### 2. Fossil as Immutable Record

The Fossil type represents a committed observation:

```nim
type Fossil* = ref object
  id: FossilId
  snapshot: SDFField
  createdAt: int64
  checksum: Hash
  observerType: string
  metadata: seq[(string, string)]
```

Key properties:
- **Private fields**: All fields are private, preventing direct modification
- **Checksum integrity**: SHA-based checksum verifies data hasn't been tampered with
- **Append-only metadata**: Metadata can be added but not modified or removed

### 3. CommitContext for Safety Integration

The CommitContext binds commits to a ForbiddenSet:

```nim
type CommitContext* = ref object
  forbiddenSet: ForbiddenSet
  commitCount: int
```

This ensures:
- Every commit is validated against safety constraints
- Commits in forbidden states are rejected with CommitError
- Commit statistics are tracked

### 4. Two-Phase Commit Pattern

The commit process follows a two-phase pattern:

1. **Validation Phase**:
   - Check if observation is already committed
   - Check if observation is in forbidden state
   - Validate against ForbiddenSet predicates

2. **Commit Phase**:
   - Mark observation as committed
   - Create Fossil with checksum
   - Increment commit counter

### 5. Bypass Escape Hatch

For testing and special cases, `commitUnchecked` provides a way to bypass ForbiddenSet validation:

```nim
proc commitUnchecked*(obs: sink Observation): Fossil
```

This is clearly marked as unsafe and should only be used when safety has been verified externally.

## Consequences

### Positive

1. **Clear ownership semantics**: The sink modifier documents intent
2. **Integrity verification**: Checksums detect tampering
3. **Safety integration**: ForbiddenSet prevents invalid commits
4. **Auditability**: Fossils have timestamps and IDs for tracking

### Negative

1. **Not strictly enforced**: Nim doesn't have Rust-style ownership, so runtime checks are needed
2. **Copy semantics**: Nim's default copy semantics mean observations could be duplicated before commit
3. **Memory overhead**: Fossils keep the full SDF snapshot

### Mitigations

1. **Runtime checks**: isCommitted flag prevents double-commit
2. **Documentation**: Clear warnings about sink semantics
3. **Future work**: Fossil compression to reduce memory (Phase 7)

## Alternatives Considered

### 1. Linear Types Library

Rejected because:
- No mature linear types library for Nim
- Would add complexity without complete safety
- Runtime checks achieve the goal adequately

### 2. Move-Only Semantics via Destructors

Considered using custom destructors to enforce single-use:

```nim
proc `=copy`*(dest: var Observation, source: Observation) {.error.}
```

Rejected because:
- Too restrictive for normal use
- Would complicate testing
- Doesn't align with Nim's design philosophy

### 3. Token-Based Commitment

Considered a token system where committing consumes a token:

```nim
type CommitToken = distinct int
proc commit(token: sink CommitToken, obs: Observation): Fossil
```

Rejected because:
- Adds unnecessary complexity
- Doesn't prevent observation reuse
- Less intuitive than sink semantics

## References

- [Nim Manual: Sink Parameters](https://nim-lang.org/docs/manual.html#procedures-sink-parameters)
- [Arrival Semantic IR Specification](../../specs/001-arrival-semantic-ir/spec.md)
- [ADR-001: Graph Structure](./ADR-001-graph-structure.md)
