## Masquerade module for Arrival Semantic IR
##
## This module provides font generation from fossils,
## allowing semantic representations to be used as "glyphs"
## in standard font systems.
##
## Usage:
##   import arrival_font/masquerade/masquerade
##
##   let font = generateFont(fossils, "MyFont")
##   writeFile("font.svg", font.toSVGFont())

# Re-export all public types and procs
import unicode
import glyph
import font

export unicode
export glyph
export font
