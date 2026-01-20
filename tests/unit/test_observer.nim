## Unit tests for Observer operations

import std/[unittest, tables, options]
import ../../src/observer/[state, observation, lens]
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]
import ../../src/asir/core/graph
import ../../src/visual/sdf/field

suite "ObserverState Tests":
  test "default observer state":
    let state = defaultObserverState()
    check state.knowledgeLevel == 0.5
    check state.emotionalState == esNeutral
    check state.observerType == otHuman

  test "create human observer":
    let state = humanObserver(0.8, esCurious, "explore")
    check state.knowledgeLevel == 0.8
    check state.emotionalState == esCurious
    check state.observerType == otHuman
    check state.intent == "explore"

  test "create AI observer":
    let state = aiObserver(1.0, "analyze")
    check state.knowledgeLevel == 1.0
    check state.emotionalState == esNeutral
    check state.observerType == otAI

  test "knowledge level clamped":
    let state1 = humanObserver(1.5)
    check state1.knowledgeLevel == 1.0
    let state2 = humanObserver(-0.5)
    check state2.knowledgeLevel == 0.0

  test "emotional modifier":
    check defaultObserverState().emotionalModifier == 0.0
    check humanObserver(0.5, esAnxious).emotionalModifier == 0.3
    check humanObserver(0.5, esFocused).emotionalModifier == -0.2

  test "observer type modifier":
    check humanObserver(0.5).observerTypeModifier == 1.0
    check aiObserver().observerTypeModifier == 0.5

  test "state validation":
    check defaultObserverState().isValid
    check not ObserverState(knowledgeLevel: 0.5, intent: "").isValid

suite "Time Tests":
  test "create time":
    let t = initTime(1.0)
    check t.toFloat == 1.0

  test "time addition":
    let a = initTime(1.0)
    let b = initTime(2.0)
    check (a + b).toFloat == 3.0

  test "time subtraction":
    let a = initTime(5.0)
    let b = initTime(2.0)
    check (a - b).toFloat == 3.0

  test "time comparison":
    let a = initTime(1.0)
    let b = initTime(2.0)
    check a < b
    check a <= b
    check not (a == b)

suite "Observation Tests":
  test "create observation":
    let sdf = newSDFField(64, 64)
    let state = defaultObserverState()
    let obs = newObservation(sdf, state)
    check obs.width == 64
    check obs.height == 64
    check not obs.isCommitted

  test "observation validity":
    let sdf = newSDFField(64, 64)
    let state = defaultObserverState()
    let obs = newObservation(sdf, state)
    check obs.isValid

  test "committed observation not valid":
    let sdf = newSDFField(64, 64)
    let state = defaultObserverState()
    var obs = newObservation(sdf, state)
    obs.markCommitted()
    check not obs.isValid

  test "forbidden observation not valid":
    let sdf = newSDFField(64, 64)
    let state = defaultObserverState()
    var obs = newObservation(sdf, state)
    obs.markForbidden()
    check not obs.isValid

suite "ObserverLens Tests":
  test "create default lens":
    let lens = newObserverLens()
    check lens != nil

  test "create parameterized lens":
    var params = initTable[string, float]()
    params["noise_scale"] = 0.2
    let lens = newObserverLens(params)
    check lens.getParam("noise_scale") == 0.2

  test "set and get param":
    let lens = newObserverLens()
    lens.setParam("custom", 0.42)
    check lens.getParam("custom") == 0.42
    check lens.getParam("missing", 0.0) == 0.0

  test "set size":
    let lens = newObserverLens()
    lens.setSize(128, 128, 2.0)
    # Size is internal but affects observation

# Helper to create a test document
proc createTestDocument(): ASIRDocument =
  result = newASIRDocument("TEST-001", "Test decision")
  result.decision.intent.strength = 0.8
  result.context.uncertainty = 0.3
  result.addOption(newOption("A", "Selected", true, 0.9))
  result.addOption(newRejectedOption("B", "Rejected", 0.5, "Reason", 0.6))
  result.effects = newEffects(hMid, rMid)

suite "Observation Generation Tests":
  test "observe creates valid observation":
    let doc = createTestDocument()
    let field = doc.toMeaningField()
    let lens = newObserverLens()
    let state = defaultObserverState()
    let t = initTime(0.0)

    let obs = lens.observe(field, state, t)
    check obs.width > 0
    check obs.height > 0
    check obs.isValid

  test "observe document convenience":
    let doc = createTestDocument()
    let lens = newObserverLens()
    let state = defaultObserverState()
    let t = initTime(0.0)

    let obs = lens.observeDocument(doc, state, t)
    check obs.isValid

  test "different observer states produce different observations":
    let doc = createTestDocument()
    let lens = newObserverLens()
    let t = initTime(0.0)

    let obs1 = lens.observeDocument(doc, humanObserver(0.2, esAnxious), t)
    let obs2 = lens.observeDocument(doc, humanObserver(1.0, esFocused), t)

    # SDF fields should differ
    var different = false
    for i in 0..<min(100, obs1.getSDF.data.len):
      if abs(obs1.getSDF.data[i] - obs2.getSDF.data[i]) > 0.001:
        different = true
        break
    check different

  test "different times produce different observations":
    let doc = createTestDocument()
    let lens = newObserverLens()
    let state = defaultObserverState()

    let obs1 = lens.observeDocument(doc, state, initTime(0.0))
    let obs2 = lens.observeDocument(doc, state, initTime(10.0))

    # SDF fields should differ due to temporal effects
    var different = false
    for i in 0..<min(100, obs1.getSDF.data.len):
      if abs(obs1.getSDF.data[i] - obs2.getSDF.data[i]) > 0.0001:
        different = true
        break
    check different

  test "AI observer produces cleaner observation":
    let doc = createTestDocument()
    let lens = newObserverLens()
    let t = initTime(0.0)

    let humanObs = lens.observeDocument(doc, humanObserver(0.5, esNeutral), t)
    let aiObs = lens.observeDocument(doc, aiObserver(0.5), t)

    # Both should be valid
    check humanObs.isValid
    check aiObs.isValid

when isMainModule:
  echo "Running observer tests..."
