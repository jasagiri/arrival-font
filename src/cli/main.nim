## CLI for Arrival Semantic IR
##
## Provides command-line interface for working with ASIR documents.
##
## Commands:
##   asir validate <file>     - Validate an ASIR document
##   asir render <file>       - Render an ASIR document to SVG
##   asir convert <file>      - Convert between YAML and JSON
##   asir font <dir>          - Generate font from ASIR files

import std/[os, strutils, parseopt]
import ../asir/[asir]
import ../asir/serialization/[json, yaml]
import ../visual/[mapping, render]
import ../fossil/[compression, extraction, exporter]
import ../safety/commit
import ../observer/[state, lens, observation]

type
  Command = enum
    cmdHelp
    cmdValidate
    cmdRender
    cmdConvert
    cmdFont

  CliOptions = object
    command: Command
    inputFile: string
    outputFile: string
    format: string
    width: int
    height: int
    verbose: bool

proc printHelp() =
  echo """
Arrival Semantic IR CLI

Usage:
  asir <command> [options] <file>

Commands:
  validate <file>    Validate an ASIR document (YAML or JSON)
  render <file>      Render an ASIR document to SVG
  convert <file>     Convert between YAML and JSON formats
  font <directory>   Generate a font from ASIR files

Options:
  -o, --output <file>   Output file path
  -f, --format <fmt>    Output format (yaml, json, svg)
  -w, --width <n>       Render width (default: 256)
  -h, --height <n>      Render height (default: 256)
  -v, --verbose         Verbose output
  --help                Show this help

Examples:
  asir validate decision.yaml
  asir render decision.yaml -o output.svg
  asir convert decision.yaml -f json -o decision.json
"""

proc parseArgs(): CliOptions =
  result = CliOptions(
    command: cmdHelp,
    width: 256,
    height: 256,
    verbose: false
  )

  var p = initOptParser()
  var positionalArgs: seq[string] = @[]

  while true:
    p.next()
    case p.kind
    of cmdEnd: break
    of cmdShortOption, cmdLongOption:
      case p.key
      of "o", "output":
        result.outputFile = p.val
      of "f", "format":
        result.format = p.val.toLowerAscii
      of "w", "width":
        result.width = parseInt(p.val)
      of "h", "height":
        result.height = parseInt(p.val)
      of "v", "verbose":
        result.verbose = true
      of "help":
        result.command = cmdHelp
        return
      else:
        echo "Unknown option: ", p.key
    of cmdArgument:
      positionalArgs.add(p.key)

  if positionalArgs.len == 0:
    return

  case positionalArgs[0].toLowerAscii
  of "validate":
    result.command = cmdValidate
    if positionalArgs.len > 1:
      result.inputFile = positionalArgs[1]
  of "render":
    result.command = cmdRender
    if positionalArgs.len > 1:
      result.inputFile = positionalArgs[1]
  of "convert":
    result.command = cmdConvert
    if positionalArgs.len > 1:
      result.inputFile = positionalArgs[1]
  of "font":
    result.command = cmdFont
    if positionalArgs.len > 1:
      result.inputFile = positionalArgs[1]
  of "help":
    result.command = cmdHelp
  else:
    echo "Unknown command: ", positionalArgs[0]
    result.command = cmdHelp

proc loadDocument(filename: string): ASIRDocument =
  ## Load an ASIR document from file
  let content = readFile(filename)

  if filename.endsWith(".json"):
    result = loadJsonString(content)
  else:
    # YAML parsing not implemented
    raise newException(ValueError, "YAML parsing not implemented. Use JSON format instead.")

proc cmdValidate(options: CliOptions) =
  ## Validate command
  if options.inputFile.len == 0:
    echo "Error: No input file specified"
    return

  if not fileExists(options.inputFile):
    echo "Error: File not found: ", options.inputFile
    return

  try:
    let doc = loadDocument(options.inputFile)
    if doc.validate():
      echo "✓ Document is valid"
    else:
      echo "✗ Document validation failed"
      quit(1)
  except:
    echo "Error loading document: ", getCurrentExceptionMsg()
    quit(1)

proc cmdRender(options: CliOptions) =
  ## Render command
  if options.inputFile.len == 0:
    echo "Error: No input file specified"
    return

  if not fileExists(options.inputFile):
    echo "Error: File not found: ", options.inputFile
    return

  try:
    let doc = loadDocument(options.inputFile)

    # Create observation
    let obsLens = newObserverLens()
    let state = defaultObserverState()
    let t = initTime(0.0)
    let obs = obsLens.observeDocument(doc, state, t)

    # Commit to fossil
    let ctx = newCommitContext()
    let fossil = ctx.commit(obs)

    # Export to SVG
    var exportOpts = defaultExportOptions()
    exportOpts.width = options.width
    exportOpts.height = options.height

    let svg = extractSVG(fossil, exportOpts)

    if options.outputFile.len > 0:
      writeFile(options.outputFile, svg)
      echo "✓ Rendered to ", options.outputFile
    else:
      echo svg
  except:
    echo "Error rendering: ", getCurrentExceptionMsg()
    quit(1)

proc cmdConvert(options: CliOptions) =
  ## Convert command
  if options.inputFile.len == 0:
    echo "Error: No input file specified"
    return

  if not fileExists(options.inputFile):
    echo "Error: File not found: ", options.inputFile
    return

  try:
    let doc = loadDocument(options.inputFile)

    let output = if options.format == "json":
      doc.toJsonString()
    else:
      doc.saveYaml()

    if options.outputFile.len > 0:
      writeFile(options.outputFile, output)
      echo "✓ Converted to ", options.outputFile
    else:
      echo output
  except:
    echo "Error converting: ", getCurrentExceptionMsg()
    quit(1)

proc cmdFont(options: CliOptions) =
  ## Font generation command
  echo "Font generation requires multiple ASIR files."
  echo "This command is a placeholder for future implementation."
  echo "Use the SVG font output from the library directly."

proc main() =
  let options = parseArgs()

  case options.command
  of cmdHelp:
    printHelp()
  of cmdValidate:
    cmdValidate(options)
  of cmdRender:
    cmdRender(options)
  of cmdConvert:
    cmdConvert(options)
  of cmdFont:
    cmdFont(options)

when isMainModule:
  main()
