## Observer State for Arrival Semantic IR
##
## The ObserverState defines who is observing the MeaningField
## and affects how the observation is rendered.

type
  EmotionalState* = enum
    ## The emotional state of the observer
    esNeutral     ## Default, balanced state
    esAnxious     ## Heightened alertness, affects visual tension
    esCurious     ## Exploratory state, affects visual openness
    esFocused     ## Concentrated attention, affects visual clarity
    esDistracted  ## Scattered attention, affects visual noise

  ObserverType* = enum
    ## The type of observer
    otHuman       ## Human observer
    otAI          ## AI/Machine observer

  ObserverState* = object
    ## Parameters defining the observer
    knowledgeLevel*: float      ## 0.0-1.0, observer's understanding
    emotionalState*: EmotionalState
    intent*: string             ## Purpose of observation
    observerType*: ObserverType

proc clamp(x, minVal, maxVal: float): float =
  ## Clamp value to range
  max(minVal, min(maxVal, x))

proc defaultObserverState*(): ObserverState =
  ## Returns default observer state for undefined observers
  result = ObserverState(
    knowledgeLevel: 0.5,
    emotionalState: esNeutral,
    intent: "general",
    observerType: otHuman
  )

proc newObserverState*(knowledgeLevel: float, emotionalState: EmotionalState,
                       intent: string, observerType: ObserverType): ObserverState =
  ## Create a new observer state
  result = ObserverState(
    knowledgeLevel: clamp(knowledgeLevel, 0.0, 1.0),
    emotionalState: emotionalState,
    intent: intent,
    observerType: observerType
  )

proc humanObserver*(knowledgeLevel: float, emotionalState: EmotionalState = esNeutral,
                    intent: string = "observe"): ObserverState =
  ## Create a human observer state
  newObserverState(knowledgeLevel, emotionalState, intent, otHuman)

proc aiObserver*(knowledgeLevel: float = 1.0, intent: string = "analyze"): ObserverState =
  ## Create an AI observer state
  ## Note: AI observers typically have esNeutral emotional state
  newObserverState(knowledgeLevel, esNeutral, intent, otAI)

proc isValid*(state: ObserverState): bool =
  ## Validate observer state
  result = state.knowledgeLevel >= 0.0 and
           state.knowledgeLevel <= 1.0 and
           state.intent.len > 0

proc emotionalModifier*(state: ObserverState): float =
  ## Get the emotional modifier for visual effects
  case state.emotionalState
  of esNeutral: 0.0
  of esAnxious: 0.3
  of esCurious: 0.1
  of esFocused: -0.2  # Reduces visual noise
  of esDistracted: 0.4

proc knowledgeModifier*(state: ObserverState): float =
  ## Get the knowledge modifier for visual complexity
  ## Higher knowledge = more detail revealed
  state.knowledgeLevel

proc observerTypeModifier*(state: ObserverState): float =
  ## Get the observer type modifier
  ## AI observers see with less "interpretation"
  case state.observerType
  of otHuman: 1.0
  of otAI: 0.5  # Less visual "noise" from interpretation

proc `$`*(state: ObserverState): string =
  ## String representation
  result = "ObserverState(" &
           "knowledge: " & $state.knowledgeLevel &
           ", emotion: " & $state.emotionalState &
           ", intent: \"" & state.intent &
           "\", type: " & $state.observerType & ")"
