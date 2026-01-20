## JSON Serialization for ASIR documents
##
## Uses stdlib json for serialization with custom conversion procs.

import std/[json, streams, options, tables, sequtils]
import ../document/[asir, decision, context, options as opts, effects, properties]

# Intent conversion
proc toJson*(intent: Intent): JsonNode =
  result = %*{
    "summary": intent.summary,
    "strength": intent.strength
  }

proc toIntent*(node: JsonNode): Intent =
  result = Intent(
    summary: node["summary"].getStr,
    strength: node["strength"].getFloat
  )

# Decision conversion
proc toJson*(decision: Decision): JsonNode =
  result = %*{
    "id": decision.id,
    "intent": decision.intent.toJson
  }

proc toDecision*(node: JsonNode): Decision =
  result = Decision(
    id: node["id"].getStr,
    intent: node["intent"].toIntent
  )

# Rejection conversion
proc toJson*(rejection: Rejection): JsonNode =
  result = %*{
    "reason": rejection.reason,
    "confidence": rejection.confidence
  }

proc toRejection*(node: JsonNode): Rejection =
  result = Rejection(
    reason: node["reason"].getStr,
    confidence: node["confidence"].getFloat
  )

# Option conversion
proc toJson*(opt: opts.Option): JsonNode =
  result = %*{
    "id": opt.id,
    "label": opt.label,
    "selected": opt.selected,
    "confidence": opt.confidence
  }
  if opt.rejection.isSome:
    result["rejection"] = opt.rejection.get.toJson

proc toOption*(node: JsonNode): opts.Option =
  result = opts.Option(
    id: node["id"].getStr,
    label: node["label"].getStr,
    selected: node["selected"].getBool,
    confidence: node.getOrDefault("confidence").getFloat(0.5)
  )
  if "rejection" in node and node["rejection"].kind != JNull:
    result.rejection = some(node["rejection"].toRejection)
  else:
    result.rejection = none(Rejection)

# Context conversion
proc toJson*(ctx: Context): JsonNode =
  result = %*{
    "constraints": ctx.constraints,
    "assumptions": ctx.assumptions,
    "uncertainty": ctx.uncertainty
  }

proc toContext*(node: JsonNode): Context =
  result = Context(
    uncertainty: node["uncertainty"].getFloat
  )
  if "constraints" in node:
    for c in node["constraints"]:
      result.constraints.add(c.getStr)
  if "assumptions" in node:
    for a in node["assumptions"]:
      result.assumptions.add(a.getStr)

# Effects conversion
proc toJson*(eff: Effects): JsonNode =
  result = %*{
    "horizon": $eff.horizon,
    "scope": eff.scope,
    "reversibility": $eff.reversibility
  }

proc toEffects*(node: JsonNode): Effects =
  result = Effects(
    horizon: parseHorizon(node["horizon"].getStr),
    reversibility: parseReversibility(node["reversibility"].getStr)
  )
  if "scope" in node:
    for s in node["scope"]:
      result.scope.add(s.getStr)

# Properties conversion
proc toJson*(props: Properties): JsonNode =
  result = %*{
    "risk": props.risk,
    "technical_debt": props.technicalDebt,
    "confidence": props.confidence
  }

proc toProperties*(node: JsonNode): Properties =
  result = Properties(
    risk: node.getOrDefault("risk").getFloat(0.0),
    technicalDebt: node.getOrDefault("technical_debt").getFloat(0.0),
    confidence: node.getOrDefault("confidence").getFloat(0.5)
  )

# ASIRDocument conversion
proc toJson*(doc: ASIRDocument): JsonNode =
  result = %*{
    "asir_version": $doc.asirVersion,
    "decision": doc.decision.toJson,
    "context": doc.context.toJson,
    "options": doc.options.mapIt(it.toJson),
    "effects": doc.effects.toJson,
    "properties": doc.properties.toJson
  }

proc toASIRDocument*(node: JsonNode): ASIRDocument =
  result = ASIRDocument(
    asirVersion: v0_1,  # Parse from string if needed
    decision: node["decision"].toDecision,
    context: node["context"].toContext,
    effects: node["effects"].toEffects
  )
  for opt in node["options"]:
    result.options.add(opt.toOption)
  if "properties" in node:
    result.properties = node["properties"].toProperties
  else:
    result.properties = newProperties()

# File I/O
proc loadJson*(path: string): ASIRDocument =
  ## Load ASIR document from JSON file
  ## Raises: IOError, JsonParsingError, ValueError
  let content = readFile(path)
  let node = parseJson(content)
  result = node.toASIRDocument

  if not result.validate():
    raise newException(ValueError, "Invalid ASIR document")

proc loadJsonString*(content: string): ASIRDocument =
  ## Load ASIR document from JSON string
  let node = parseJson(content)
  result = node.toASIRDocument

  if not result.validate():
    raise newException(ValueError, "Invalid ASIR document")

proc saveJson*(doc: ASIRDocument, path: string) =
  ## Save ASIR document to JSON file
  let node = doc.toJson
  writeFile(path, $node)

proc toJsonString*(doc: ASIRDocument, pretty: bool = true): string =
  ## Convert ASIR document to JSON string
  let node = doc.toJson
  if pretty:
    result = pretty(node)
  else:
    result = $node

# Helper for mapping
import std/sequtils
proc mapIt[T, R](s: seq[T], op: proc(x: T): R): seq[R] =
  result = newSeq[R](s.len)
  for i, x in s:
    result[i] = op(x)
