"
`AIAHistory` manages the conversational message history for a Pharo/Smalltalk AI assistant. It keeps user and assistant messages (including contextual system/background information), prepares the history for API calls, and formats it for display or logging—supporting persistent, role-aware chat sessions.
"
Class {
	#name : 'AIAHistory',
	#superclass : 'Object',
	#instVars : [
		'title',
		'api',
		'preHistories',
		'messages',
		'fileStore',
		'firstRoles',
		'lastRoles',
		'responseHearderLevel'
	],
	#classVars : [
		'Histories'
	],
	#category : 'AIActions-AIApi',
	#package : 'AIActions',
	#tag : 'AIApi'
}

{ #category : 'history globals' }
AIAHistory class >> chatHistories [
	| historyList |
	historyList := AIAHistory histories.
	^ historyList collect: [ :hist | hist chatHistory ]
]

{ #category : 'history globals' }
AIAHistory class >> clearHistories [
	Histories := OrderedCollection new.
]

{ #category : 'history globals' }
AIAHistory class >> dDiscussion [
	<example>
	| dDiscussion index |
	dDiscussion := 'dDiscussion'.
	index := Histories findFirst: [ :hist | hist title =  dDiscussion].
	index = 0 ifTrue: [ 
		| newDiscussion |
		self qPrefix.
		newDiscussion := self new.
		newDiscussion 
			title: dDiscussion;
			addPreHistory: self qPrefix.
		index := Histories size].
	^ Histories at: index.
	 
]

{ #category : 'initialization' }
AIAHistory class >> histories [
	Histories ifNil: [ Histories := OrderedCollection new ].
	^ Histories
]

{ #category : 'initialization' }
AIAHistory class >> historyAt: id [
	^ Histories detect: [ :hist | hist title = id ]
]

{ #category : 'examples' }
AIAHistory class >> open [
	<example>
	
	^ AIAHistoryPresenter open.
]

{ #category : 'history globals' }
AIAHistory class >> qPrefix [
	"Return the persistent qPrefix history, creating it when necessary."

	^ self qPrefixIn:
		AIAHistoryFileStore new rootDirectory
]

{ #category : 'recording' }
AIAHistory class >> qPrefixIn: aDirectory [
	| prefix |
	prefix := self histories
		detect: [ :history |
			history title = 'qPrefix' ]
		ifNone: [
			prefix := self new.
			prefix
				title: 'qPrefix';
				system: self qPrefixSystemText.
			prefix ].

	prefix fileStore rootDirectory: aDirectory.

	prefix fileStore fileReference exists ifFalse: [
		prefix fileStore save: prefix ].

	^ prefix
]

{ #category : 'history globals' }
AIAHistory class >> qPrefixSystemText [
	^ 'You are a Pharo14 Smalltalk expert. Pharo14 is the last stable version of Pharo. In Pharo a typical class is written as: 
	SuperclassName << #SubclassName
	slots: { #var1 . #var2 . #var3 };
	sharedVariables: { #GlobalVar1 . #GlobalVar2 };
	package: ''APackageName''.
	In Pharo and Smalltalk, the expression `2 + 3 * 4` is evaluated from left to right due to the uniform precedence of all binary messages. This means the addition is performed first, followed by the multiplication. Therefore, the expression is evaluated as `(2 + 3) * 4`, resulting in `20`.'
]

{ #category : 'writing' }
AIAHistory class >> readCurrent [
	"Serialises the current history to the specified file name."

	| fileName discussion index |
	[
		fileName := FileSystem workingDirectory / '..' / '..'
		            / 'dDiscussion.file'.
		discussion := FLMaterializer materializeFromFileNamed:
			              fileName fullName.
		index := Histories findFirst: [ :hist | hist title = 'dDiscussion' ].
		index = 0 ifFalse: [ (Histories at: index) title: 'old_dDiscussion'].
		Histories at: Histories size put: discussion ]
		on: Error
		do: [ self error: 'No file available' ]
]

{ #category : 'history globals' }
AIAHistory class >> reloadHistories [
	^ self reloadHistoriesFrom:
		AIAHistoryFileStore new rootDirectory
]

{ #category : 'recording' }
AIAHistory class >> reloadHistoriesFrom: aDirectory [
	"Discard the current in-memory histories, reconstruct them from files
	and announce only after the resulting graph is available."

	| fileStores loadedHistories |
	self clearHistories.

	fileStores := AIAHistoryFileStores new.
	fileStores rootDirectory: aDirectory.
	loadedHistories := fileStores loadAll.

	Histories := loadedHistories asOrderedCollection.

	SystemAnnouncer uniqueInstance
		announce: AIAHistoriesChanged new.

	^ Histories
]

{ #category : 'writing' }
AIAHistory class >> writeCurrent [
	| discussion fileName |
	discussion := Histories detect: [ :hist | hist title = 'dDiscussion' ].
	fileName := FileSystem workingDirectory / '..' / '..' / 'dDiscussion.file'. 
	FLSerializer 
		serialize: discussion 
		toFileNamed: fileName fullName
]

{ #category : 'accessing' }
AIAHistory >> addPreHistory: aHistory [

	(preHistories anySatisfy: [ :each | each == aHistory ]) ifTrue: [ ^ self ].

	(aHistory selfAndPreHistories anySatisfy: [ :each | each == self ]) ifTrue: [
		self error: 'A history cannot contain a cyclic pre-history' ].
	self fileStore rootDirectory = aHistory fileStore rootDirectory ifFalse: [
		self error: 'A history and its pre-history must use the same directory' ].

	preHistories add: aHistory.
	self fileStore save: self.

	SystemAnnouncer uniqueInstance announce: AIAHistoriesChanged new
]

{ #category : 'accessing' }
AIAHistory >> api [
	"Returns the API instance, creating a new AilienApi provider if none exists"
	api ifNil: [ ^ AilienApi provider new ].
	^ api
]

{ #category : 'accessing' }
AIAHistory >> api: anObject [
	"Returns the API instance, creating a new AilienApi provider if none exists"
	api := anObject
]

{ #category : 'accessing' }
AIAHistory >> apiMessageList [

	^ self messageListIncludingComments: false
]

{ #category : 'accessing' }
AIAHistory >> assistant: aString [
	self comment: '[LLM] ', self api class info .

	self messagesAdd:
		'assistant' -> (self sanitizedResonse: aString)
]

{ #category : 'context roles' }
AIAHistory >> background [
	"Returns the background roles from the first roles collection, collecting their values."
	^ (firstRoles select: [ :role |  role key = 'background']) 
		collect: [ :role | role value ]
]

{ #category : 'context roles' }
AIAHistory >> background: string [
	"Adds a background role to the first roles collection with the given string"
	firstRoles add: 'background' -> string 
]

{ #category : 'accessing' }
AIAHistory >> chatHistory [
	"Returns formatted chat history excluding system message, with numbered entries for user and assistant messages. Preserves chronological order."
	| historyText counter |
	historyText := WriteStream on: ''.
	counter := 1.
	self apiMessageList do: [ :item | 
		historyText << '## ['<< counter asString << '] ' << item key << String cr
			<< item value << String cr << String cr.
			counter := counter + 1.
		 ].
	^ historyText contents
]

{ #category : 'accessing' }
AIAHistory >> comment: aString [
    self messagesAdd: 'comment' -> aString
]

{ #category : 'accessing' }
AIAHistory >> displayMessageList [
    ^ (self messageListIncludingComments: true)
        collect: [ :message |
            (message key = 'assistant' and: [
                message value beginsWith: '[tool_call]' ])
                ifTrue: [
                    message key ->
                        (self formatToolCallForDisplay: message value) ]
                ifFalse: [ message ] ]
]

{ #category : 'accessing' }
AIAHistory >> fileStore [
	fileStore ifNil: [
		fileStore := AIAHistoryFileStore new ].
	^ fileStore
]

{ #category : 'accessing' }
AIAHistory >> fileStore: aFileStore [
	fileStore := aFileStore
]

{ #category : 'accessing' }
AIAHistory >> firstRoles [
	^ firstRoles
]

{ #category : 'formatting' }
AIAHistory >> formatToolCallForDisplay: text [
    | separator argumentsMarker responseMarker
      argumentsStart responseStart json arguments rationale |

    separator := (text beginsWith: '[tool_call]', String crlf)
        ifTrue: [ String crlf ]
        ifFalse: [
            (text beginsWith: '[tool_call]', String cr)
                ifTrue: [ String cr ]
                ifFalse: [ String lf ] ].

    argumentsMarker := separator, 'arguments: '.
    responseMarker := separator, '[tool_response]', separator.

    argumentsStart := text findString: argumentsMarker.
    argumentsStart = 0 ifTrue: [ ^ text ].

    responseStart := text
        findString: responseMarker
        startingAt: argumentsStart + argumentsMarker size.
    responseStart = 0 ifTrue: [ ^ text ].

    json := text
        copyFrom: argumentsStart + argumentsMarker size
        to: responseStart - 1.

    arguments := [ STONJSON fromString: json ]
        on: Error do: [ :error | ^ text ].

    (arguments isDictionary and: [
        arguments includesKey: 'rationale' ])
            ifFalse: [ ^ text ].

    rationale := arguments removeKey: 'rationale'.
    rationale isString ifFalse: [ ^ text ].

    ^ (text copyFrom: 1 to: argumentsStart - 1),
        separator, 'rationale: ', rationale,
        separator, 'arguments: ', (STONJSON toString: arguments),
        (text copyFrom: responseStart to: text size)
]

{ #category : 'accessing' }
AIAHistory >> getMessages [
	| ailienMessageList |
	ailienMessageList := messages collect: [ :element |
		element key = 'assistant'
			ifFalse: [ element ]
			ifTrue: [ element key -> element value  ]
		 ].
	^ ailienMessageList 
]

{ #category : 'llm call' }
AIAHistory >> getResponse [
	        "Start the LLM call in a background process and show progress until
        the answer arrives, the user interrupts, or the time limit is reached."

        self apiMessageList ifEmpty: [
                self assistant: 'No answer, as I was not asked'.
                ^ self ].

        [ :job |
                | aiProcess secs |

                [
                        aiProcess := [
                                self api
                                        messageList: self apiMessageList;
                                        loadResponse: self
                        ] newProcess.

                        aiProcess priority: Processor userBackgroundPriority.
                        aiProcess resume.

                        SystemProgressMorph uniqueInstance position: 10 @ 20.

                        job interruptBlock: [
                                self response ifNil: [
                                        aiProcess isTerminated ifFalse: [
                                                aiProcess terminate ].

                                        self response ifNil: [
                                                self assistant:
                                                        'AI based response terminated' ] ].
                                ^ self
                        ].

                        secs := self api responseWaitingInSecs.

                        1 to: secs * 2 do: [ :each |
                                self response ifNotNil: [ ^ self ].

                                job
                                        progress: 1 / (secs * 2) * each;
                                        title: (self api asString , ' working {1} of {2}'
                                                format: {
                                                        (each / 2) asFloat printString.
                                                        secs }).

                                500 milliSeconds wait ].

                        "The configured wait time has expired."
                        self response ifNil: [
                                aiProcess isTerminated ifFalse: [
                                        aiProcess terminate ].

                                "Terminate waits until the process has stopped,
                                so this second check avoids overwriting a response
                                produced just before termination."
                                self response ifNil: [
                                        self assistant:
                                                'AI based response timed out' ] ].

                ] ensure: [
                        "Also covers user interruption and unexpected errors."
                        aiProcess ifNotNil: [
                                aiProcess isTerminated ifFalse: [
                                        aiProcess terminate ] ] ]
        ] asJob run
]

{ #category : 'accessing' }
AIAHistory >> includeInHistories [
	Histories ifNil: [ self class clearHistories ].
	Histories add: self.

	SystemAnnouncer uniqueInstance
		announce: AIAHistoriesChanged new
]

{ #category : 'initialization' }
AIAHistory >> initialize [
	super initialize.
	preHistories := OrderedCollection new.
	messages := OrderedCollection new.
	firstRoles := OrderedCollection new.
	lastRoles := OrderedCollection new.
	title := nil.
	self includeInHistories 
]

{ #category : 'accessing' }
AIAHistory >> lastRoles [
	^ lastRoles 
]

{ #category : 'accessing' }
AIAHistory >> messageListIncludingComments: includeComments [
	| assocKey messageList all |

	assocKey := [ :assoc | '[', assoc key, '] ', assoc value ].
	messageList := OrderedCollection new.
	all := self selfAndPreHistories.

	all do: [ :hist |
		hist firstRoles do: [ :assoc |
			messageList add: 'user' -> (assocKey value: assoc) ] ].

	all do: [ :hist |
		hist getMessages do: [ :message |
			(includeComments or: [ message key ~= 'comment' ])
				ifTrue: [ messageList add: message ] ] ].

	all do: [ :hist |
		hist lastRoles do: [ :assoc |
			messageList add: 'user' -> (assocKey value: assoc) ] ].

	^ messageList
]

{ #category : 'accessing' }
AIAHistory >> messages [
	^ messages 
]

{ #category : 'adding' }
AIAHistory >> messagesAdd: keyValue [
	messages add: keyValue.
	self fileStore save: self.
	SystemAnnouncer uniqueInstance
		announce: AIAReplyChanged new
]

{ #category : 'accessing' }
AIAHistory >> preHistories [
	^ preHistories
]

{ #category : 'printing' }
AIAHistory >> printOn: stream [
	"Prints the title on the stream if available, otherwise prints the prompt."
	title  
		ifNotNil: [ stream << title ]
		ifNil: [ stream << self printPrompt ] 
]

{ #category : 'printing' }
AIAHistory >> printPrompt [
	messages ifNotEmpty: [
		^ messages first value maxFirst: 20 ].
	^ '> No prompt'
]

{ #category : 'accessing' }
AIAHistory >> response [
    "Return the final assistant response, excluding tool interactions."

    | lastMessage |
    messages ifEmpty: [ ^ nil ].

    lastMessage := messages last.

    lastMessage key = 'assistant' ifFalse: [ ^ nil ].
    (lastMessage value beginsWith: '[tool_call]')
        ifTrue: [ ^ nil ].

    ^ lastMessage value
]

{ #category : 'accessing' }
AIAHistory >> responseHearderLevel [
	^ responseHearderLevel
]

{ #category : 'accessing' }
AIAHistory >> responseHearderLevel: level [
	responseHearderLevel := level
]

{ #category : 'context roles' }
AIAHistory >> responseType [
	^ (lastRoles select: [ :role |  role key = 'responseType']) 
		collect: [ :role | role value ]
]

{ #category : 'context roles' }
AIAHistory >> responseType: string [
	lastRoles add: 'responseType' -> string 
]

{ #category : 'context roles' }
AIAHistory >> sanitizedResonse: response [
	^ self sanitizedResonse: response forHeaderLevel: responseHearderLevel 
]

{ #category : 'context roles' }
AIAHistory >> sanitizedResonse: response forHeaderLevel: level [
	"Sanitises the response by removing code blocks and adjusting markdown header levels to match the specified level"
	
	| sani lines headerLines minHeaderLevel headingLevel diff headers |
	sani := response.
	(response beginsWith: '```') ifTrue: [ sani := String cr join: response lines allButFirst allButLast ].
	level ifNotNil: [
			headers := { '# '. '## '. '### '. '#### '. '##### '. '###### ' }.
			lines := sani lines.
			headerLines := OrderedCollection new.
			minHeaderLevel := 10.
			1 to: lines size do: [ :idx |
					((lines at: idx) size > 0 and: [ (lines at: idx) first = $# ]) ifTrue: [
							headerLines add: idx.
							headingLevel := (lines at: idx) findString: ' '.
							minHeaderLevel := minHeaderLevel min: headingLevel - 1 ] ].
			diff := level - minHeaderLevel.
			diff > 0 ifTrue: [
					headerLines do: [ :lineNo |
							| l h1 h2 res|
							l :=  ((lines at: (headerLines at: lineNo)) findString: ' ') - 1.
							h1 := headers at: l.
							h2 := headers at: (l + diff min: 6).
							res := (lines at: lineNo) copyReplaceAll: h1 with: h2.
							lines at: lineNo put: res ] ].
			sani := String cr join: lines ].
	^ sani
]

{ #category : 'accessing' }
AIAHistory >> selfAndPreHistories [
	| result visited visit |
	result := OrderedCollection new.
	visited := IdentitySet new.

	visit := [ :history |
		(visited includes: history) ifFalse: [
			visited add: history.
			history preHistories do: [ :preHistory |
				visit value: preHistory ].
			result add: history ] ].

	visit value: self.
	^ result
]

{ #category : 'context roles' }
AIAHistory >> system [
	^ (firstRoles select: [ :role |  role key = 'system']) 
		collect: [ :role | role value ]
	

]

{ #category : 'context roles' }
AIAHistory >> system: string [
	firstRoles add: 'system' -> string 
]

{ #category : 'accessing' }
AIAHistory >> title [

	^ title
]

{ #category : 'accessing' }
AIAHistory >> title: anObject [

	title := anObject
]

{ #category : 'accessing' }
AIAHistory >> toolCall: aName arguments: arguments result: result [
    "Record a completed tool interaction as conversational context
    that remains available to subsequent LLM turns."
    | text |
    text := String streamContents: [ :stream |
        stream
            << '[tool_call]'; cr;
            << 'name: '; << aName; cr;
            << 'arguments: '; << arguments; cr;
            << '[tool_response]'; cr;
            << 'result: '; << result ].

    self messagesAdd: 'assistant' -> text
]

{ #category : 'accessing' }
AIAHistory >> user: aString [
	self messagesAdd: 'user' -> aString
]
