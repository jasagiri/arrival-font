## Render pipeline for Arrival Semantic IR
##
## Provides the complete rendering pipeline from ASIR document
## to final visual output.

import mapping
import sdf/[field, primitives, operations]
import ../asir/document/asir
import ../observer/[state, lens, observation]

type
  RenderOptions* = object
    ## Options for rendering
    width*: int
    height*: int
    resolution*: float
    observer*: ObserverState
    time*: Time

proc defaultRenderOptions*(): RenderOptions =
  ## Create default render options
  RenderOptions(
    width: 256,
    height: 256,
    resolution: 1.0,
    observer: defaultObserverState(),
    time: initTime(0.0)
  )

proc renderDirect*(doc: ASIRDocument, options: RenderOptions = defaultRenderOptions()): SDFField =
  ## Render an ASIR document directly to SDF without observer lens
  ## This uses the visual mapping rules directly
  render(doc, options.width, options.height, options.resolution)

proc renderWithObserver*(doc: ASIRDocument, options: RenderOptions = defaultRenderOptions()): Observation =
  ## Render an ASIR document through the observer lens
  ## This applies observer-dependent effects
  let lens = newObserverLens()
  lens.setSize(options.width, options.height, options.resolution)
  lens.observeDocument(doc, options.observer, options.time)

proc renderPipeline*(doc: ASIRDocument, options: RenderOptions = defaultRenderOptions()): SDFField =
  ## Full render pipeline with observer
  ## Returns the SDF field from the observation
  let obs = renderWithObserver(doc, options)
  obs.getSDF

proc `$`*(options: RenderOptions): string =
  ## String representation
  result = "RenderOptions(size: " & $options.width & "x" & $options.height &
           ", observer: " & $options.observer.observerType & ")"
