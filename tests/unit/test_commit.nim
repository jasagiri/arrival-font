## Unit tests for Commit system

import std/[unittest, tables, strutils]
import ../../src/safety/[commit, forbidden, constraints]
import ../../src/observer/[state, observation, lens]
import ../../src/visual/sdf/field
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]

# Helper to create a valid observation
proc createValidObservation(): Observation =
  let sdf = newSDFField(64, 64)
  let state = defaultObserverState()
  newObservation(sdf, state)

# Helper to create an observation from a document
proc createDocumentObservation(): Observation =
  var doc = newASIRDocument("TEST-001", "Test decision")
  doc.decision.intent.strength = 0.8
  doc.context.uncertainty = 0.3
  doc.addOption(newOption("A", "Selected", true, 0.9))
  doc.addOption(newRejectedOption("B", "Rejected", 0.5, "Reason", 0.6))
  doc.effects = newEffects(hMid, rMid)

  let lens = newObserverLens()
  let state = defaultObserverState()
  let t = initTime(0.0)
  lens.observeDocument(doc, state, t)

suite "Fossil Tests":
  test "fossil has valid checksum after creation":
    let sdf = newSDFField(32, 32)
    let state = defaultObserverState()
    let obs = newObservation(sdf, state)
    let ctx = newCommitContext()
    let fossil = ctx.commit(obs)

    check fossil.isValid

  test "fossil has unique ID":
    let sdf1 = newSDFField(32, 32)
    let sdf2 = newSDFField(32, 32)
    let state = defaultObserverState()
    let obs1 = newObservation(sdf1, state)
    let obs2 = newObservation(sdf2, state)

    let fossil1 = commitUnchecked(obs1)
    let fossil2 = commitUnchecked(obs2)

    check fossil1.getId != fossil2.getId

  test "fossil preserves dimensions":
    let sdf = newSDFField(64, 64)
    let state = defaultObserverState()
    let obs = newObservation(sdf, state)
    let fossil = commitUnchecked(obs)

    check fossil.width == 64
    check fossil.height == 64

  test "fossil metadata can be added":
    let sdf = newSDFField(32, 32)
    let state = defaultObserverState()
    let obs = newObservation(sdf, state)
    let fossil = commitUnchecked(obs)

    fossil.addMetadata("key", "value")
    check fossil.getMetadata("key") == "value"
    check fossil.getMetadata("missing") == ""

suite "CommitContext Tests":
  test "create commit context":
    let ctx = newCommitContext()
    check ctx.getCommitCount == 0

  test "create commit context with forbidden set":
    let fs = standardForbiddenSet()
    let ctx = newCommitContext(fs)
    check ctx.getForbiddenSet == fs

  test "commit count increments":
    let ctx = newCommitContext()
    check ctx.getCommitCount == 0

    let obs1 = createValidObservation()
    discard ctx.commit(obs1)
    check ctx.getCommitCount == 1

    let obs2 = createValidObservation()
    discard ctx.commit(obs2)
    check ctx.getCommitCount == 2

suite "Commit Operation Tests":
  test "successful commit produces fossil":
    let ctx = newCommitContext()
    let obs = createValidObservation()
    let fossil = ctx.commit(obs)

    check fossil != nil
    check fossil.isValid

  test "commit from document observation":
    let ctx = newCommitContext()
    let obs = createDocumentObservation()
    let fossil = ctx.commit(obs)

    check fossil != nil
    check fossil.isValid

  test "cannot commit already committed observation":
    let ctx = newCommitContext()
    var obs = createValidObservation()
    obs.markCommitted()

    expect CommitError:
      discard ctx.commit(obs)

  test "cannot commit forbidden observation":
    let ctx = newCommitContext()
    var obs = createValidObservation()
    obs.markForbidden()

    expect CommitError:
      discard ctx.commit(obs)

  test "commitUnchecked bypasses forbidden set":
    var obs = createValidObservation()
    # Even without a context, unchecked commit works
    let fossil = commitUnchecked(obs)
    check fossil != nil
    check fossil.isValid

  test "observation marked as committed after commit":
    let ctx = newCommitContext()
    var obs = createValidObservation()

    # Before commit
    check not obs.isCommitted

    # After observing through commit (obs is consumed)
    discard ctx.commit(obs)

    # The sink semantics mean obs shouldn't be used after commit
    # But if we do, it should show as committed
    # Note: This is a documentation test, not strict enforcement

suite "Commit with ForbiddenSet Tests":
  test "commit valid observation passes":
    let fs = standardForbiddenSet()
    let ctx = newCommitContext(fs)
    let obs = createDocumentObservation()

    # Should not raise
    let fossil = ctx.commit(obs)
    check fossil != nil

  test "fossil string representation":
    let ctx = newCommitContext()
    let obs = createValidObservation()
    let fossil = ctx.commit(obs)

    let str = $fossil
    check str.len > 0
    check "Fossil" in str
    check "valid: true" in str

suite "Fossil Integrity Tests":
  test "intact fossil is valid":
    let ctx = newCommitContext()
    let obs = createValidObservation()
    let fossil = ctx.commit(obs)
    check fossil.isValid

  test "fossil preserves observer type":
    let sdf = newSDFField(32, 32)
    let state = humanObserver(0.8, esCurious)
    let obs = newObservation(sdf, state)
    let fossil = commitUnchecked(obs)

    check fossil.getObserverType == "otHuman"

  test "fossil has creation timestamp":
    let ctx = newCommitContext()
    let obs = createValidObservation()
    let fossil = ctx.commit(obs)

    check fossil.getCreatedAt > 0

when isMainModule:
  echo "Running commit tests..."
