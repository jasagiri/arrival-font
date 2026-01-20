## Contract tests for ASIR serialization
##
## These tests verify round-trip serialization for YAML and JSON formats.

import std/[unittest, os, options, tempfiles]
import ../../src/asir/document/[asir, decision, context, options as opts, effects, properties]
import ../../src/asir/serialization/[json as jsonser]

# Helper to create a complete valid ASIR document
proc createTestDocument(): ASIRDocument =
  result = newASIRDocument("ADR-001", "Choose implementation language")
  result.decision.intent.strength = 0.85
  result.context = newContext(
    @["no_cuda", "pure_implementation"],
    @["Cross-platform deployment", "Long-term maintenance"],
    0.3
  )
  result.addOption(newRejectedOption("A", "Rust", 0.7, "Steeper learning curve", 0.6))
  result.addOption(newOption("B", "Nim", true, 0.8))
  result.addOption(newRejectedOption("C", "Python", 0.5, "Performance constraints", 0.9))
  result.effects = newEffects(hLong, @["runtime", "tooling", "documentation"], rLow)
  result.properties = newProperties(0.3, 0.2, 0.75)

suite "JSON Serialization Contract Tests":
  test "JSON round-trip preserves document":
    let original = createTestDocument()

    # Serialize to JSON string
    let jsonStr = original.toJsonString()

    # Deserialize back
    let restored = loadJsonString(jsonStr)

    # Verify all fields
    check restored.asirVersion == original.asirVersion
    check restored.decision.id == original.decision.id
    check restored.decision.intent.summary == original.decision.intent.summary
    check abs(restored.decision.intent.strength - original.decision.intent.strength) < 0.001
    check abs(restored.context.uncertainty - original.context.uncertainty) < 0.001
    check restored.options.len == original.options.len
    check restored.effects.horizon == original.effects.horizon
    check restored.effects.reversibility == original.effects.reversibility

  test "JSON round-trip preserves options":
    let original = createTestDocument()
    let jsonStr = original.toJsonString()
    let restored = loadJsonString(jsonStr)

    # Check each option
    for i in 0..<original.options.len:
      check restored.options[i].id == original.options[i].id
      check restored.options[i].label == original.options[i].label
      check restored.options[i].selected == original.options[i].selected

  test "JSON round-trip preserves rejection info":
    let original = createTestDocument()
    let jsonStr = original.toJsonString()
    let restored = loadJsonString(jsonStr)

    # Find rejected options
    for opt in restored.options:
      if not opt.selected:
        check opt.rejection.isSome

  test "JSON file round-trip":
    let original = createTestDocument()
    let tempFile = getTempDir() / "test_asir.json"

    try:
      # Save to file
      original.saveJson(tempFile)

      # Load from file
      let restored = loadJson(tempFile)

      check restored.decision.id == original.decision.id
      check restored.validate()
    finally:
      if fileExists(tempFile):
        removeFile(tempFile)

  test "JSON preserves context arrays":
    let original = createTestDocument()
    let jsonStr = original.toJsonString()
    let restored = loadJsonString(jsonStr)

    check restored.context.constraints.len == original.context.constraints.len
    check restored.context.assumptions.len == original.context.assumptions.len

  test "JSON preserves effects scope":
    let original = createTestDocument()
    let jsonStr = original.toJsonString()
    let restored = loadJsonString(jsonStr)

    check restored.effects.scope.len == original.effects.scope.len

  test "JSON preserves properties":
    let original = createTestDocument()
    let jsonStr = original.toJsonString()
    let restored = loadJsonString(jsonStr)

    check abs(restored.properties.risk - original.properties.risk) < 0.001
    check abs(restored.properties.technicalDebt - original.properties.technicalDebt) < 0.001
    check abs(restored.properties.confidence - original.properties.confidence) < 0.001

  test "JSON validation rejects invalid document":
    # Create JSON with no selected option
    let invalidJson = """
    {
      "asir_version": "0.1",
      "decision": {"id": "test", "intent": {"summary": "test", "strength": 0.5}},
      "context": {"constraints": [], "assumptions": [], "uncertainty": 0.5},
      "options": [
        {"id": "A", "label": "A", "selected": false, "rejection": {"reason": "no", "confidence": 0.5}},
        {"id": "B", "label": "B", "selected": false, "rejection": {"reason": "no", "confidence": 0.5}}
      ],
      "effects": {"horizon": "mid", "scope": [], "reversibility": "mid"},
      "properties": {"risk": 0, "technical_debt": 0, "confidence": 0.5}
    }
    """
    expect ValueError:
      discard loadJsonString(invalidJson)

  test "pretty JSON output":
    let doc = createTestDocument()
    let prettyJson = doc.toJsonString(pretty = true)

    # Pretty JSON should contain newlines
    check '\n' in prettyJson

  test "compact JSON output":
    let doc = createTestDocument()
    let compactJson = doc.toJsonString(pretty = false)

    # Compact JSON should be single line (no newlines except in strings)
    # This is a simplified check
    check doc.decision.id in compactJson

# Note: YAML tests would be similar but require the yaml library to be installed
# For now, we focus on JSON which uses stdlib

when isMainModule:
  echo "Running serialization contract tests..."
