"
# Class Comment for AilienApi

## Purpose and Role in the System

The `AilienApi` class serves as an abstract base class for interacting with various AI providers' APIs. It manages the configuration and interaction with AI models, handling the setup of API endpoints, message history, and response processing. The class is designed to be extended by specific API provider subclasses, each of which implements the provider-specific details.

## Main Collaborators or Dependencies

- **Subclasses**: Specific API provider classes (e.g., `OpenAIApi`, `GrokApi`, `ClaudeApi`) that extend `AilienApi` to provide provider-specific implementations.
- **AilienApiTool**: A class that provides tool specifications for the AI interactions.
- **AilienInnerCall**: A class that handles inner calls to the AI API, managing tool calls and responses.

## Important Invariants or Design Constraints

1. **Model Validation**: The class ensures that the model used for AI interactions is validated against the available models provided by the specific API provider.
2. **Message History Management**: The class maintains a history of messages exchanged with the AI, ensuring that the conversation context is preserved.
3. **Error Handling**: The class provides mechanisms for handling API errors and responses, ensuring that errors are properly logged and communicated.

## Illustrative Usage Examples

### Example 1: Setting Up an API Provider

```smalltalk
AilienApi provider: OpenAIApi.
AilienApi defaultModel: 1.
```

This example sets the default provider to `OpenAIApi` and configures the default model to the first available model in the provider's model list.

### Example 2: Creating a New Instance with a Specific Model

```smalltalk
| api |
api := AilienApi newOnModel: 2.
api messageList: #('user' -> 'Hello, how are you?').
api apiGenerateUrl.
```

This example creates a new instance of `AilienApi` configured to use the second available model. It sets a message list and generates the API URL for the interaction.

## Summary

The `AilienApi` class is a crucial component in the system for managing interactions with various AI providers. It abstracts the common functionalities required for API interactions, allowing specific providers to implement their unique details. The class ensures robust handling of model configurations, message histories, and error responses, providing a solid foundation for building AI-driven applications.
"
Class {
	#name : 'AilienApi',
	#superclass : 'Object',
	#instVars : [
		'model',
		'messageList',
		'history',
		'responseWaitingInSecs',
		'reasoningLevel',
		'toolsEnabled'
	],
	#classVars : [
		'AllToolsEnabled',
		'ErrorResponse',
		'LastHistory',
		'Provider'
	],
	#classInstVars : [
		'modelLLM',
		'toolsEnabledDefault'
	],
	#category : 'AIActions-AIApi',
	#package : 'AIActions',
	#tag : 'AIApi'
}

{ #category : 'accessing' }
AilienApi class >> allToolsEnabled [
    "Global master switch for advertising tools to all providers."
    ^ AllToolsEnabled ifNil: [ true ]
]

{ #category : 'accessing' }
AilienApi class >> allToolsEnabled: aBoolean [
	"Enable or disable tool advertisements globally, without changing provider or instance settings."

	(#( true false ) includes: aBoolean) ifFalse: [ self error: 'Expected a Boolean' ].
	AllToolsEnabled := aBoolean
]

{ #category : 'backgrounds' }
AilienApi class >> background01 [
	^ '[BACKGROUND]
I am Kasper Østerbye, a retired computer science professor, specializes in programming language design, runtime systems, and AI integration. With experience in machine code for PDP-12, Forth on PDP-10, Smalltalk, Simula, Beta, and Interlisp, he now focuses on Pharo for its tight language-runtime integration. Kasper builds the full chain from application (Pharo) to raw JSON LLM calls, experimenting with message roles, metadata, non-linear conversation graphs, parallel branches, and custom context injection to shape LLM interaction architecture.
He views programming as cognition, exploring shared principles between runtime architecture and consciousness. His research investigates the boundaries of dialogue-based intelligence through precise, controlled prompt experiments, not for productivity but to understand and challenge intelligence structuring. Kasper interacts with the model as an "AIlien," expecting independent, non-human reasoning. He blends technical rigor with dry humor, valuing clarity, curiosity, and playful exploration of complexity.

[RESPONSESTYLE]
Responses must be concise (no more than ~20 lines), information-dense, and analytically precise.  
No emojis or tables are ever allowed.  
Clarity, brevity, and technical focus are essential.

Quite another matter - I can''t read, and need a computer to convert your answer into something I can ask it to read. So 1) Please give short (20 * 72 characters) answers, and 2) avoid tables. I basically understood what you wrote as an explanation, so the intro and conclusion are the only things of interest. Does that make sense?'
]

{ #category : 'AI models' }
AilienApi class >> defaultModel [
	"A default that is no longer in the list falls back to the first model."
	self = AilienApi ifTrue: [ self error: 'Requires a concrete Api' ].
	(modelLLM isNil or: [ (self modelNames includes: modelLLM) not ])
		ifTrue: [ modelLLM := self modelNames first ].
	^ modelLLM
]

{ #category : 'AI models' }
AilienApi class >> defaultModel: modelNumber [
	modelLLM := self modelNames
		at: modelNumber
		ifAbsent: [ self modelNames first ]
]

{ #category : 'responses' }
AilienApi class >> errorResponse [
	^ ErrorResponse
]

{ #category : 'responses' }
AilienApi class >> errorResponse: aString [
	ErrorResponse := aString
]

{ #category : 'accessing' }
AilienApi class >> info [
    "Answer the current model, provider, and reasoning level."

    | provider model api levels level index title |

    provider := self provider.
    model := provider defaultModel.
    title := model , '@' , provider name asString.

    api := provider new.
    api model: model.
    levels := api reasoningLevels.

    levels ifEmpty: [ ^ title ].

    level := api reasoningLevel.
    index := levels indexOf: level asSymbol.

    index = 0 ifTrue: [ ^ title ].
    ^ '[' , index asString , '/', levels size asString , '] ' , title
]

{ #category : 'private' }
AilienApi class >> initialize [ 
	modelLLM := MistralApi modelNames first.
	Provider := MistralApi.
	ErrorResponse := nil.
	
	
]

{ #category : 'accessing' }
AilienApi class >> lastHistory [
	^ LastHistory
]

{ #category : 'AI models' }
AilienApi class >> modelNames [
    "Return model names from the active configuration."
    self = AilienApi ifTrue: [ ^ self provider modelNames ].
    ^ AIAiliensFile current modelNamesFor: self name
]

{ #category : 'AI models' }
AilienApi class >> modelNamesAndReasoning [
    "Return models and reasoning levels from the active configuration."
    self = AilienApi ifTrue: [
        ^ self provider modelNamesAndReasoning ].
    ^ AIAiliensFile current modelNamesAndReasoningFor: self name
]

{ #category : 'instance creation' }
AilienApi class >> newOnModel: modelId [
	self = AilienApi
		ifTrue: [ ^ self provider newOnModel: modelId ]
		ifFalse: [ ^ self new model: (self modelNames at: modelId) ]
		
]

{ #category : 'AI models' }
AilienApi class >> noOfModels [

	^ self modelNames size
]

{ #category : 'backgrounds' }
AilienApi class >> playground01 [
	^ 
'AilienApi providerAndModels.
AilienApi provider.

AilienApi info. 
AilienApi provider: OpenAIApi .
AilienApi provider: GrokApi .
AilienApi provider: ClaudeApi.
AilienApi provider: GeminiApi.
AilienApi provider: MistralApi.
AilienApi provider: MistralApiWithTools.
AilienApi provider: OllamaApi.
AilienApi provider: TogetherApi .


MistralApi modelNames.
MistralApi defaultModel: 1.

GrokApi modelNames.
GrokApi defaultModel: 3.

ClaudeApi modelNames.
ClaudeApi defaultModel: 1.

GeminiApi modelNames.
GeminiApi defaultModel: 3.

OpenAIApi modelNames.
OpenAIApi defaultModel: 1.

TogetherApi modelNames.
TogetherApi defaultModel: 2.

OllamaApi modelNames.
OllamaApi defaultModel: 4.

AIACommentBuilding language: ''British''.'
]

{ #category : 'provider' }
AilienApi class >> provider [
	Provider ifNil: [ self initialize ].
	^ Provider 
]

{ #category : 'provider' }
AilienApi class >> provider: aProvider [

	| providers |
	providers := self providers.
	(providers includes: aProvider) ifTrue: [
			Provider := aProvider.
			^ self ].
	(aProvider isInteger and: [ aProvider between: 1 and: self providers size  ]) ifTrue: [
			Provider := providers at: aProvider.
			^ self ].
	Provider := MistralApi
]

{ #category : 'provider' }
AilienApi class >> providerAndModels [
    "Answer concrete providers with their available models."

    ^ self providers collect: [ :provider |
        { provider. provider modelNames } ]
]

{ #category : 'provider' }
AilienApi class >> providers [
    "Return the installed providers named in the active configuration,
    in configuration order."

    | configuration |
    configuration := AIAiliensFile current.

    ^ (configuration providerNames collect: [ :providerName |
        configuration providerClassFor: providerName ])
        select: [ :cls | cls package name = 'AIActions' ]
]

{ #category : 'responses' }
AilienApi class >> reasoningLevelsFor: modelName [
    "Return reasoning levels for a model from the active configuration."
    | association |
    association := self modelNamesAndReasoning
        detect: [ :each | each key = modelName ]
        ifNone: [ ^ #() ].
    ^ association value
]

{ #category : 'accessing' }
AilienApi class >> toolsEnabled [
    toolsEnabledDefault ifNil: [ toolsEnabledDefault := true ].
    ^ toolsEnabledDefault
]

{ #category : 'accessing' }
AilienApi class >> toolsEnabled: aBoolean [
    toolsEnabledDefault := aBoolean
]

{ #category : 'accessing' }
AilienApi class >> toolsEnabledFor: modelName [
    ^ self toolsEnabled
]

{ #category : 'adding' }
AilienApi >> addJsonHistory: jsonHistory for: item [
	"Adds a message to the JSON history based on its role and content"

	item key = 'assistant'
		ifTrue: [ "Handle both dict (from tool loop) and string (from aHistory assistant:)"
				item value isDictionary
					ifTrue: [ jsonHistory add: item value ]
					ifFalse: [
							jsonHistory add: (Dictionary newFrom: {
										 ('role' -> 'assistant').
										 ('content' -> item value) }) ] ]
		ifFalse: [
				item key = 'tool'
					ifTrue: [
							jsonHistory add: (Dictionary newFrom: {
										 ('role' -> 'tool').
										 ('tool_call_id' -> (item value at: 'tool_call_id')).
										 ('content' -> (item value at: 'content')) }) ]
					ifFalse: [
							jsonHistory add: (Dictionary newFrom: {
										 ('role' -> item key).
										 ('content' -> item value) }) ] ]
]

{ #category : 'accessing' }
AilienApi >> apiGenerateUrl [
	"Returns the URL endpoint for the AI provider's API, combining base URL with model-specific path. Subclasses must implement this method to provide provider-specific API routing."
	^ self class apiGenerateUrl
]

{ #category : 'responses' }
AilienApi >> errorResponse: jsonResponse [
	"Returns the error response string, either the provided error message or the default error response if none is set"
	ErrorResponse isNil 
		ifTrue: [ ^ 'Error bla bla: ' , jsonResponse ]
		ifFalse: [ ^ ErrorResponse ]
]

{ #category : 'trait tools support' }
AilienApi >> executeToolNamed: aName withArgs: args [
    | executionArgs |
    executionArgs := args copy.
    executionArgs removeKey: 'rationale' ifAbsent: [].

    self toolList do: [ :toolClass |
        | tool |
        tool := toolClass new.
        tool name = aName ifTrue: [
            ^ tool executeTool: executionArgs ] ].

    ^ 'Unknown tool: ', aName
]

{ #category : 'accessing' }
AilienApi >> history [

	^ history
]

{ #category : 'initialization' }
AilienApi >> initialize [
    super initialize.
    self model: self class defaultModel.
    self responseWaitingInSecs: 20 * 60.
]

{ #category : 'adding' }
AilienApi >> innerCallClass [
	^ AilienInnerCall
]

{ #category : 'accessing' }
AilienApi >> jsonHistory [
    | jsonHistory |
    jsonHistory := OrderedCollection new.
    messageList do: [ :item | self addJsonHistory: jsonHistory for: item ].
    ^ jsonHistory asArray
]

{ #category : 'responses' }
AilienApi >> loadResponse: aHistory [
	| maxTurns  |
	history := aHistory.
	maxTurns := 50.
	1 to: maxTurns do: [ :turn |
			| inner |
			inner := (self innerCallClass on: self turn: turn) innerCall.
			inner = '*notool*' ifTrue: [ ^ self ].
			].
	history assistant: ('API Error: tried more than the {1} allowed TOOLS calls' format: { maxTurns })
]

{ #category : 'accessing' }
AilienApi >> messageList [

	^ messageList
]

{ #category : 'accessing' }
AilienApi >> messageList: anObject [
	"Sets the message list for the API interaction, storing role-content pairs in chronological order for conversation history management"
	messageList := anObject
]

{ #category : 'accessing' }
AilienApi >> model [
	"Returns the current model name used for AI interactions. If none set, defaults to the first available model from the subclass's model list."

	^ model
]

{ #category : 'accessing' }
AilienApi >> model: anObject [
	"Sets the model for AI interactions. Validates input and updates instance state. Preserves existing history. Returns the model name."
	model := anObject
]

{ #category : 'printing' }
AilienApi >> printOn: aStream [
	aStream << self class name asString << ': ' << self model.
]

{ #category : 'accessing' }
AilienApi >> reasoningLevel [
    "Answer the explicit level, the configured default,
    or the middle available level."

    | selected levels |

    reasoningLevel ifNotNil: [ ^ reasoningLevel ].

    selected := AIAReasoningSettings levelForModel: self model.
    selected ifNotNil: [ ^ selected ].

    levels := self reasoningLevels.
    ^ levels ifEmpty: [ nil ] ifNotEmpty: [ levels middle ]
]

{ #category : 'accessing' }
AilienApi >> reasoningLevel: aString [
    reasoningLevel := aString
]

{ #category : 'accessing' }
AilienApi >> reasoningLevels [
    ^ self class reasoningLevelsFor: self model
]

{ #category : 'adding' }
AilienApi >> responseError: parsed hist: aHistory [
	"Handles API error responses by adding the error message to the conversation history"

	| error |
	error := parsed at: 'error'.
	aHistory assistant: 'API Error: ' , (error at: 'type') , ' - ' , (error at: 'message') "from: self".
	^ self
]

{ #category : 'accessing' }
AilienApi >> responseWaitingInSecs [
	"Returns the timeout duration in seconds for waiting for an AI response"

	^ responseWaitingInSecs
]

{ #category : 'accessing' }
AilienApi >> responseWaitingInSecs: anObject [
	"Sets the timeout duration in seconds for waiting for an AI response"

	responseWaitingInSecs := anObject
]

{ #category : 'adding' }
AilienApi >> toolSpecification [
    | all |
    all := AilienApiTool toolList collect: [ :toolClass |
        | spec parameters properties |
        spec := toolClass new evaluateTool.
        parameters := (spec at: 'function') at: 'parameters'.
        properties := parameters at: 'properties'.

        properties at: 'rationale' put: (Dictionary newFrom: {
            'type' -> 'string'.
            'description' -> 'For simple tool calls, briefly state their purpose. For investigative or dependent tool calls, explicitly describe all three elements: (1) what was learned from previous calls, (2) what remains uncertain, and (3) why the chosen action is preferable to alternatives. Do not merely describe the action itself.' }).

        parameters at: 'required' put:
            ((parameters at: 'required') copyWith: 'rationale').

        spec ].
    ^ all
]

{ #category : 'accessing' }
AilienApi >> toolsEnabled [
    "The global switch takes precedence over instance and provider settings."
    AilienApi allToolsEnabled ifFalse: [ ^ false ].
    toolsEnabled ifNotNil: [ ^ toolsEnabled ].
    ^ self class toolsEnabledFor: self model
]

{ #category : 'accessing' }
AilienApi >> toolsEnabled: anObject [

	toolsEnabled := anObject
]

{ #category : 'accessing' }
AilienApi >> znClientEntity [
    | entity  |

    entity := {
        'model' -> model.
        'messages' -> self jsonHistory.
        'stream' -> false
    } asOrderedCollection .

    self toolsEnabled ifTrue: [ entity add: 'tools' -> self toolSpecification  ].
    self reasoningLevel ifNotNil: [ :level | entity add: 'reasoning_effort' -> level  ].
    ^ entity asArray 
]
