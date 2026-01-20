## Fossil module for Arrival Semantic IR
##
## This module provides fossil extraction and export functionality.
## Fossils are immutable snapshots of committed observations.
##
## Usage:
##   import arrival_font/fossil/fossil
##
##   let svg = fossil.extractSVG(myFossil)
##   writeFile("output.svg", svg)
##
##   let compressed = fossil.extractCompressed(myFossil)

# Re-export all public types and procs
import compression
import extraction
import exporter

export compression
export extraction
export exporter
