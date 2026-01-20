# Package

version       = "0.0.1"
author        = "Arrival Font Team"
description   = "Arrival Semantic IR - A graph-based semantic representation system"
license       = "MIT"
srcDir        = "src"
bin           = @["cli/main"]

# Dependencies

requires "nim >= 2.0.0"
# Note: YAML support uses a built-in stub. For full YAML parsing, use JSON format.

# Tasks

task test, "Run test suite":
  exec "testament pattern 'tests/**/*.nim'"

task docs, "Generate API documentation":
  exec "nim doc --project --outdir:docs/api src/asir/asir.nim"

task build, "Build the library":
  exec "nim c -d:release src/asir/asir.nim"

task cli, "Build CLI tool":
  exec "nim c -d:release -o:asir src/cli/main.nim"
