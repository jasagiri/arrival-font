## Safety module for Arrival Semantic IR
##
## This module provides safety constraints and forbidden sets
## that prevent invalid or dangerous semantic states.
##
## Usage:
##   import arrival_font/safety/safety
##
##   let fs = standardForbiddenSet()
##   if fs.violates(graph):
##     echo "Graph violates safety constraints"
##
##   let proximity = fs.approachingBoundary(graph)
##   if proximity > 0.8:
##     echo "Warning: approaching forbidden boundary"

# Re-export all public types and procs
import forbidden
import constraints

export forbidden
export constraints
