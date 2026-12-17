"
Tests that tool support in `OpenAIApi` can be switched on and off, both at provider (class) level and per instance, and that the generated request entity reflects that setting. Also verifies that reasoning models disable tools by default and send a `reasoning_effort` field instead.
"
Class {
	#name : 'AilienApiToolsTest',
	#superclass : 'TestCase',
	#category : 'AIActions-Tests-AIApi-Tests',
	#package : 'AIActions-Tests',
	#tag : 'AIApi-Tests'
}

{ #category : 'tests' }
AilienApiToolsTest >> testAllToolsAdvertiseRationale [
    AilienApi basicNew toolSpecification do: [ :spec |
        | parameters properties |
        parameters := (spec at: 'function') at: 'parameters'.
        properties := parameters at: 'properties'.

        self assert: (properties includesKey: 'rationale').
        self assert: ((properties at: 'rationale') at: 'type')
            equals: 'string'.
        self assert: ((parameters at: 'required')
            includes: 'rationale') ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testClaudeToolsRespectInstanceSettingAndUseRegistry [
    | original api entity tools |
    original := AilienApi allToolsEnabled.
    [
        AilienApi allToolsEnabled: true.
        api := ClaudeApi new.
        api messageList: #(); toolsEnabled: true.
        entity := api znClientEntity.
        self assert: (entity count: [ :each | each key = 'tools' ]) equals: 1.
        tools := entity asDictionary at: 'tools'.
        self assert: tools size equals: AilienApiTool toolList size.
        self assert: (tools allSatisfy: [ :tool | tool includesKey: 'input_schema' ]).
        api toolsEnabled: false.
        self deny: (api znClientEntity asDictionary includesKey: 'tools')
    ] ensure: [ AilienApi allToolsEnabled: original ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testDispatchAcceptsLegacyArguments [
    | args result |
    args := Dictionary newFrom: { 'value' -> 'example' }.

    result := AilienApiToolRationaleStub
        executeToolNamed: 'rationaleStub'
        withArgs: args.

    self assert: result equals: args
]

{ #category : 'tests' }
AilienApiToolsTest >> testDispatchRemovesRationale [
    | args result |
    args := Dictionary newFrom: {
        'value' -> 'example'.
        'rationale' -> 'Testing the tool' }.

    result := AilienApiToolRationaleStub
        executeToolNamed: 'rationaleStub'
        withArgs: args.

    self assert: result equals:
        (Dictionary newFrom: { 'value' -> 'example' }).

    self assert: (args at: 'rationale')
        equals: 'Testing the tool'
]

{ #category : 'tests' }
AilienApiToolsTest >> testExecuteToolNamed [
    "A registered tool can be found by name and executed
    without involving an LLM or conversation history."

    | result |

    result := AilienApiTool
        executeToolNamed: 'getClassInfo'
        withArgs: (Dictionary newFrom: {
            'className' -> 'AilienApiTool' }).

    self assert: result isString.
    self assert: (result includesSubstring: 'AilienApiTool').
    self assert: (result includesSubstring: 'executeTool:').
]

{ #category : 'tests' }
AilienApiToolsTest >> testGlobalSwitchDoesNotDisableToolExecution [
    | original result |
    original := AilienApi allToolsEnabled.
    [
        AilienApi allToolsEnabled: false.
        result := AilienApiTool executeToolNamed: 'getClassInfo'
            withArgs: { 'className' -> 'AilienApiTool' } asDictionary.
        self assert: (result includesSubstring: 'AilienApiTool')
    ] ensure: [ AilienApi allToolsEnabled: original ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testGlobalToolsSwitchControlsAllProviderRequests [
    | original |
    original := AilienApi allToolsEnabled.
    [
        AilienApi providers do: [ :provider |
            | api enabled disabled |
            api := provider new.
            api messageList: #(); toolsEnabled: true.
            AilienApi allToolsEnabled: true.
            enabled := api znClientEntity asDictionary.
            AilienApi allToolsEnabled: false.
            disabled := api znClientEntity asDictionary.
            self assert: (enabled includesKey: 'tools') description: provider name.
            self deny: (disabled includesKey: 'tools') description: provider name.
            self deny: api toolsEnabled description: provider name ]
    ] ensure: [ AilienApi allToolsEnabled: original ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testInstanceOverrideDoesNotChangeProviderSetting [
    | original api |

    original := OpenAIApi toolsEnabled.

    [
        OpenAIApi toolsEnabled: false.
        api := OpenAIApi new.

        self deny: api toolsEnabled.

        api toolsEnabled: true.

        self assert: api toolsEnabled.
        self deny: OpenAIApi toolsEnabled
    ]
    ensure: [
        OpenAIApi toolsEnabled: original ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testInstanceUsesProviderToolsSetting [
    | original api |

    original := OpenAIApi toolsEnabled.

    [
        OpenAIApi toolsEnabled: false.
        api := OpenAIApi new.

        self deny: api toolsEnabled
    ]
    ensure: [
        OpenAIApi toolsEnabled: original ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testLynxAvailable [
    "Verify that the installed Lynx is accessible from Pharo."

    self assert: ApiToolWebReader new lynxAvailable
]

{ #category : 'tests' }
AilienApiToolsTest >> testLynxReadUrl [
    "Verify that Lynx retrieves readable text rather than raw HTML."

    | result |

    result := ApiToolWebReader new
        lynxReadUrl: 'https://example.com'.

    self assert: (result includesSubstring: 'documentation examples').
    self deny: (result includesSubstring: '<html').
    self assert: result isNotEmpty
]

{ #category : 'tests' }
AilienApiToolsTest >> testOriginalToolSpecificationsArePreserved [
    | originals specifications |
    originals := AilienApiTool toolList collect: [ :cls |
        cls new evaluateTool ].
    specifications := AilienApi basicNew toolSpecification.

    self assert: specifications size equals: originals size.

    specifications with: originals do: [ :spec :original |
        | copy parameters |
        copy := spec deepCopy.
        parameters := (copy at: 'function') at: 'parameters'.

        (parameters at: 'properties')
            removeKey: 'rationale' ifAbsent: [].

        parameters at: 'required' put:
            ((parameters at: 'required')
                reject: [ :each | each = 'rationale' ]).

        self assert: copy equals: original ]
]

{ #category : 'tests' }
AilienApiToolsTest >> testProviderToolsAreEnabledByDefault [
    self assert: OpenAIApi toolsEnabled
]

{ #category : 'tests' }
AilienApiToolsTest >> testRequestContainsToolsWhenEnabled [
    | api entity |

    api := OpenAIApi new.
    api
        toolsEnabled: true;
        messageList: #().

    entity := api znClientEntity asDictionary.

    self assert: (entity includesKey: 'tools')
]

{ #category : 'tests' }
AilienApiToolsTest >> testRequestOmitsToolsWhenDisabled [
    | api entity |

    api := OpenAIApi new.
    api
        toolsEnabled: false;
        messageList: #().

    entity := api znClientEntity asDictionary.

    self deny: (entity includesKey: 'tools')
]

{ #category : 'tests' }
AilienApiToolsTest >> testToolsCanBeDisabledForInstance [
    | api |

    api := OpenAIApi new.
    api toolsEnabled: false.

    self deny: api toolsEnabled
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderContinuesAfterError [
    "Verify that a failed URL does not prevent processing subsequent URLs."

    | reader result |

    reader := ApiToolWebReader new.
    reader returnRaw: false.

    result := reader executeTool:
        { 'website' -> {
            'not-a-valid-url'.
            'https://example.com'
        } } asDictionary.

    self assert: (result includesSubstring: 'ERROR accessing not-a-valid-url').
    self assert: (result includesSubstring: 'documentation examples')
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderInvalidUrl [
    "Verify that an invalid URL produces an error message
    without interrupting tool execution."

    | reader result |

    reader := ApiToolWebReader new.
    reader returnRaw: false.

    result := reader executeTool:
        { 'website' -> { 'not-a-valid-url' } } asDictionary.

    self assert: (result includesSubstring: 'ERROR accessing').
    self assert: (result includesSubstring: 'not-a-valid-url')
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderLynxReducesSize [
    "Verify that Lynx substantially reduces the size of retrieved HTML."

    | reader args raw text |

    reader := ApiToolWebReader new.
    args := { 'website' -> { 'https://example.com' } } asDictionary.

    reader returnRaw: true.
    raw := reader executeTool: args.

    reader returnRaw: false.
    text := reader executeTool: args.

    self assert: text isNotEmpty.
    self assert: raw size > (text size * 3)
        description: 'Raw: ', raw size asString,
            ', Lynx: ', text size asString
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderMultipleUrls [
    "Verify that multiple URLs are processed in one request."

    | result |

    result := ApiToolWebReader new executeTool:
        { 'website' -> {
            'https://example.com'.
            'https://www.wikipedia.org'
        } } asDictionary.

    self assert: (result includesSubstring: 'URL: https://example.com').
    self assert: (result includesSubstring: 'URL: https://www.wikipedia.org').
    self assert: (result includesSubstring: 'documentation examples')
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderRejectsInvalidTimeout [
    "Verify that nonpositive timeout values are rejected."

    | reader |

    reader := ApiToolWebReader new.

    self
        should: [ reader timeoutSeconds: 0 ]
        raise: Error.

    self
        should: [ reader timeoutSeconds: -1 ]
        raise: Error
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderReturnsRawHtml [
    "Verify that returnRaw forces HTML retrieval through ZnClient."

    | reader result |

    reader := ApiToolWebReader new.
    reader returnRaw: true.

    result := reader executeTool:
        { 'website' -> { 'https://example.com' } } asDictionary.

    self assert: (result includesSubstring: 'documentation examples').
    self assert: (result includesSubstring: '<html')
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderUsesLynx [
    "Verify that returnRaw: false retrieves readable text using Lynx."

    | reader result |

    reader := ApiToolWebReader new.
    reader returnRaw: false.

    result := reader executeTool:
        { 'website' -> { 'https://example.com' } } asDictionary.

    self assert: (result includesSubstring: 'documentation examples').
    self deny: (result includesSubstring: '<html').
    self assert: result isNotEmpty
]

{ #category : 'tests' }
AilienApiToolsTest >> testWebReaderWithTimeout [
    "Verify that Lynx retrieves readable text with a configured timeout."

    | reader result |

    reader := ApiToolWebReader new.
    reader returnRaw: false.
    reader timeoutSeconds: 15.

    result := reader executeTool:
        { 'website' -> { 'https://example.com' } } asDictionary.

    self assert: (result includesSubstring: 'documentation examples').
    self deny: (result includesSubstring: '<html')
]
