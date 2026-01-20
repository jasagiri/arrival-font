## Unit tests for ASIR document operations

import std/[unittest, options]
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]
import ../../src/asir/core/[nodes, edges, graph]

suite "Intent Tests":
  test "create intent":
    let intent = newIntent("Test decision", 0.8)
    check intent.summary == "Test decision"
    check intent.strength == 0.8

  test "intent strength clamped":
    let intent1 = newIntent("Test", 1.5)
    check intent1.strength == 1.0
    let intent2 = newIntent("Test", -0.5)
    check intent2.strength == 0.0

  test "intent validation":
    check newIntent("Valid", 0.5).isValid
    check not Intent(summary: "", strength: 0.5).isValid

suite "Decision Tests":
  test "create decision":
    let dec = newDecision("ADR-001", "Choose language", 0.9)
    check dec.id == "ADR-001"
    check dec.intent.summary == "Choose language"
    check dec.intent.strength == 0.9

  test "decision validation":
    check newDecision("id", "summary", 0.5).isValid
    check not Decision(id: "", intent: newIntent("s", 0.5)).isValid

suite "Context Tests":
  test "create context":
    let ctx = newContext(0.3)
    check ctx.uncertainty == 0.3
    check ctx.constraints.len == 0

  test "add constraints":
    var ctx = newContext(0.5)
    ctx.addConstraint("no_cuda")
    ctx.addConstraint("pure_nim")
    check ctx.constraints.len == 2
    check ctx.constraints[0] == "no_cuda"

  test "context validation":
    check newContext(0.5).isValid
    check not Context(uncertainty: 1.5).isValid

suite "Option Tests":
  test "create selected option":
    let opt = newOption("A", "Option A", true, 0.9)
    check opt.id == "A"
    check opt.label == "Option A"
    check opt.selected
    check opt.confidence == 0.9

  test "create rejected option":
    let opt = newRejectedOption("B", "Option B", 0.7, "Too complex", 0.8)
    check not opt.selected
    check opt.rejection.isSome
    check opt.rejection.get.reason == "Too complex"

  test "option validation":
    check newOption("id", "label", true).isValid
    # Rejected without reason is invalid
    check not opts.Option(id: "id", label: "l", selected: false, rejection: none(Rejection)).isValid

suite "Effects Tests":
  test "create effects":
    let eff = newEffects(hLong, rLow)
    check eff.horizon == hLong
    check eff.reversibility == rLow

  test "horizon to radius":
    check hShort.toRadius == 50.0
    check hMid.toRadius == 100.0
    check hLong.toRadius == 200.0

  test "reversibility to bleed":
    check rHigh.toBleed == 0.0
    check rMid.toBleed == 0.3
    check rLow.toBleed == 0.7

suite "Properties Tests":
  test "default properties":
    let props = newProperties()
    check props.risk == 0.0
    check props.technicalDebt == 0.0
    check props.confidence == 0.5

  test "custom properties":
    let props = newProperties(0.3, 0.2, 0.8)
    check props.risk == 0.3
    check props.technicalDebt == 0.2
    check props.confidence == 0.8

suite "ASIRDocument Tests":
  test "create document":
    let doc = newASIRDocument("ADR-001", "Choose language")
    check doc.asirVersion == v0_1
    check doc.decision.id == "ADR-001"

  test "add options":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newOption("A", "Option A", true, 0.8))
    doc.addOption(newRejectedOption("B", "Option B", 0.6, "Not chosen", 0.7))
    check doc.options.len == 2

  test "validation - valid document":
    var doc = newASIRDocument("ADR-001", "Test decision")
    doc.decision.intent.strength = 0.8
    doc.context.uncertainty = 0.3
    doc.addOption(newOption("A", "Nim", true, 0.9))
    doc.addOption(newRejectedOption("B", "Rust", 0.7, "Learning curve", 0.6))
    doc.effects = newEffects(hLong, rLow)
    check doc.validate()

  test "validation - no selected option":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newRejectedOption("A", "A", 0.5, "No", 0.5))
    doc.addOption(newRejectedOption("B", "B", 0.5, "No", 0.5))
    check not doc.validate()

  test "validation - multiple selected options":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newOption("A", "A", true, 0.5))
    doc.addOption(newOption("B", "B", true, 0.5))
    check not doc.validate()

  test "validation - duplicate option IDs":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newOption("A", "First A", true, 0.5))
    doc.addOption(newRejectedOption("A", "Second A", 0.5, "Dup", 0.5))
    check not doc.validate()

  test "validation - less than 2 options":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newOption("A", "Only one", true, 0.5))
    check not doc.validate()

suite "MeaningField Conversion Tests":
  test "toMeaningField creates graph":
    var doc = newASIRDocument("ADR-001", "Test decision")
    doc.decision.intent.strength = 0.8
    doc.context.uncertainty = 0.3
    doc.addOption(newOption("A", "Selected", true, 0.9))
    doc.addOption(newRejectedOption("B", "Rejected", 0.5, "Reason", 0.6))
    doc.effects = newEffects(hMid, rMid)

    let graph = doc.toMeaningField()
    check graph.nodeCount > 0
    check graph.edgeCount > 0

  test "toMeaningField creates decision node":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newOption("A", "A", true))
    doc.addOption(newRejectedOption("B", "B", 0.5, "R", 0.5))

    let graph = doc.toMeaningField()
    let decisionNodes = graph.getAllNodes(nkDecision)
    check decisionNodes.len == 1

  test "toMeaningField creates option nodes":
    var doc = newASIRDocument("ADR-001", "Test")
    doc.addOption(newOption("A", "A", true))
    doc.addOption(newRejectedOption("B", "B", 0.5, "R", 0.5))
    doc.addOption(newRejectedOption("C", "C", 0.5, "R", 0.5))

    let graph = doc.toMeaningField()
    let optionNodes = graph.getAllNodes(nkOption)
    check optionNodes.len == 3

  test "roundtrip conversion":
    var original = newASIRDocument("ADR-001", "Test decision")
    original.decision.intent.strength = 0.8
    original.context.uncertainty = 0.3
    original.addOption(newOption("A", "Selected", true, 0.9))
    original.addOption(newRejectedOption("B", "Rejected", 0.5, "Reason", 0.6))
    original.effects = newEffects(hMid, rMid)

    let graph = original.toMeaningField()
    let restored = graph.toASIRDocument()

    check restored.decision.id == original.decision.id
    check restored.options.len == original.options.len

when isMainModule:
  echo "Running ASIR tests..."
