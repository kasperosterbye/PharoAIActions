"
# ClaudeInnerCall

A specialised inner call handler for Claude AI API interactions, extending the base `AilienInnerCall` functionality with Claude-specific response processing and tool call management.

## Purpose

`ClaudeInnerCall` manages the execution flow of Claude API calls, handling tool use responses, processing assistant messages, and managing conversation state. It serves as the bridge between the outer AI context and Claude's specific response format, particularly for tool-based interactions.

## Key Responsibilities

- **Tool Call Processing**: Handles Claude's `tool_use` content blocks and executes corresponding tools
- **Response Management**: Processes Claude API responses, extracting text content and tool calls
- **Error Handling**: Manages API errors and provides appropriate fallback behaviour
- **Conversation Flow**: Maintains conversation history with proper role assignments and content formatting

## Usage

```smalltalk
""Create a Claude inner call for processing tool interactions""
outer := AilienOuter new.
innerCall := ClaudeInnerCall on: outer turn: 1.

""The inner call will automatically process Claude responses and handle tool calls""
innerCall innerCall.

""Inspect the conversation history after processing""
outer history
```

## Implementation Notes

The class overrides the `check` method to handle Claude's specific response format, particularly the distinction between text content and tool use blocks. When tool calls are present, it processes each one and adds the results to the conversation history with proper `tool_result` formatting.

The `processToolCall:` method creates properly formatted tool result entries that Claude can understand in subsequent interactions, maintaining the conversation flow for multi-turn tool-assisted dialogues.
"
Class {
	#name : 'ClaudeInnerCall',
	#superclass : 'AilienInnerCall',
	#category : 'AIActions-AIApi',
	#package : 'AIActions',
	#tag : 'AIApi'
}

{ #category : 'adding' }
ClaudeInnerCall >> check [
	"Continues tool calls, writes assistant content, or handles api errors and empty replies"

	| message toolCalls text |
	(llmReply includesKey: 'error') ifTrue: [
		self responseError.
		^ '*notool*' ].
	message := llmReply at: 'content'.
	toolCalls := message select: [ :block | (block at: 'type') = 'tool_use' ].
	toolCalls isEmpty ifFalse: [ ^ message ].
	text := message
		detect: [ :block | (block at: 'type') = 'text' ]
		ifFound: [ :block | block at: 'text' ]
		ifNone: [
			'API Error: no text in reply. stop_reason: '
				, (llmReply at: 'stop_reason' ifAbsent: [ nil ]) asString
				, ', details: '
				, (STONJSON toString: (llmReply at: 'stop_details' ifAbsent: [ nil ])) ].
	outer history assistant: text.
	^ '*notool*'
]

{ #category : 'adding' }
ClaudeInnerCall >> handleToolCall [
	"Handles the tool calls by processing each call and adding the result to the message list"
    (toolCall select: [ :call | (call at: 'type') = 'tool_use' ])
        do: [ :call | outer messageList add: (self processToolCall: call) ]
]

{ #category : 'adding' }
ClaudeInnerCall >> messageListAdd [
	"Adds the tool call to the message list for the outer object"
	outer messageList add: 'assistant' -> toolCall. 
]

{ #category : 'adding' }
ClaudeInnerCall >> processToolCall: call history: aHistory [
    "Execute a Claude tool call, record it, and return a native tool result."
    | name arguments result |

    name := call at: 'name'.
    arguments := call at: 'input'.

    result := AilienApiTool
        executeToolNamed: name
        withArgs: arguments.

    aHistory
        toolCall: name
        arguments: (STONJSON toString: arguments)
        result: result.

    ^ 'user' -> (Dictionary newFrom: {
        'role' -> 'user'.
        'content' -> { Dictionary newFrom: {
            'type' -> 'tool_result'.
            'tool_use_id' -> (call at: 'id').
            'content' -> result } } })
]
