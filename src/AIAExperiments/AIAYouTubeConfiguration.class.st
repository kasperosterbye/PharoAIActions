Class {
	#name : 'AIAYouTubeConfiguration',
	#superclass : 'Object',
	#instVars : [
		'groups',
		'groupSettings',
		'channelSettings',
		'currentGroup'
	],
	#category : 'AIAExperiments-YouTube',
	#package : 'AIAExperiments',
	#tag : 'YouTube'
}

{ #category : 'instance creation' }
AIAYouTubeConfiguration class >> fromString: aString [
    ^ self new
        parse: aString;
        yourself
]

{ #category : 'as yet unclassified' }
AIAYouTubeConfiguration >> automaticallyDownloadEpisodesFor: aChannelName [
    | policy |

    policy := self episodesFor: aChannelName.

    policy ifNil: [ ^ true ].

    ^ policy = 'automatic'
]

{ #category : 'as yet unclassified' }
AIAYouTubeConfiguration >> channelGroups [
    "Return groups in the format expected by AIAYouTubeUI."

    ^ groups keys collect: [ :groupName |
        groupName ->
            ((groups at: groupName)
                collect: [ :channelName | channelName asSymbol ])
    ]
]

{ #category : 'initialization' }
AIAYouTubeConfiguration >> channelsInGroup: aGroupName [
    ^ groups at: aGroupName ifAbsent: [ #() ]
]

{ #category : 'episode' }
AIAYouTubeConfiguration >> episodesFor: aChannelName [
    ^ self setting: #episodes forChannel: aChannelName
]

{ #category : 'as yet unclassified' }
AIAYouTubeConfiguration >> groupForChannel: aChannelHandle [
    "Return the group containing the specified channel."

    ^ groups keys
        detect: [ :groupName |
            (groups at: groupName)
                includes: aChannelHandle asString ]
        ifNone: [
            self error: 'Unknown channel: ',
                aChannelHandle asString ]
]

{ #category : 'accessing' }
AIAYouTubeConfiguration >> groupSettings [
    ^ groupSettings
]

{ #category : 'initialization' }
AIAYouTubeConfiguration >> groups [
    ^ groups keys
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> groupsDictionary [
    ^ groups
]

{ #category : 'initialization' }
AIAYouTubeConfiguration >> initialize [
    super initialize.
    groups := OrderedDictionary new.
    groupSettings := Dictionary new.
    channelSettings := Dictionary new

]

{ #category : 'accessing' }
AIAYouTubeConfiguration >> latestFor: aChannelName [
    ^ self setting: #latest forChannel: aChannelName
]

{ #category : 'initialization' }
AIAYouTubeConfiguration >> parse: aString [
    aString lines do: [ :line |
        self parseLine: line ]
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> parseChannel: aString [
    | parts channelName setting |

    currentGroup ifNil: [ ^ self ].

    parts := (aString allButFirst: 2) splitOn: '@'.
    channelName := parts first trimBoth.

    (groups at: currentGroup)
        add: channelName.

    parts size > 1 ifTrue: [
        setting := parts second trimBoth.
        self parseChannelSetting: setting for: channelName
    ]
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> parseChannelSetting: aString for: aChannelName [
    | settings |

    settings := channelSettings
        at: aChannelName
        ifAbsentPut: [ Dictionary new ].

    self
        parseSetting: aString
        into: settings
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> parseGroup: aString [
    | groupName |

    groupName := (aString allButFirst: 2) trimBoth.
    currentGroup := groupName.

    groups
        at: groupName
        put: OrderedCollection new.

    groupSettings
        at: groupName
        put: Dictionary new
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> parseLine: aString [
    | trimmed |

    trimmed := aString trimBoth.

    (trimmed beginsWith: '# ') ifTrue: [
        ^ self parseGroup: trimmed ].

    (trimmed beginsWith: '@ ') ifTrue: [
        ^ self parseSetting: trimmed ].

    (trimmed beginsWith: '- ') ifTrue: [
        ^ self parseChannel: trimmed ]
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> parseSetting: aString [
    currentGroup ifNil: [ ^ self ].

    self
        parseSetting: (aString allButFirst: 2)
        into: (groupSettings at: currentGroup)
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> parseSetting: aString into: aDictionary [
    | colonIndex key value |

    colonIndex := aString indexOf: $:.
    colonIndex = 0 ifTrue: [ ^ self ].

    key := (aString first: colonIndex - 1)
        trimBoth asSymbol.

    value := (aString allButFirst: colonIndex)
        trimBoth.

    key = #latest ifTrue: [
        value := value asInteger ].

    aDictionary at: key put: value
]

{ #category : 'parsing' }
AIAYouTubeConfiguration >> setting: aKey forChannel: aChannelName [
    | groupName overrides |

    groupName := groups keys
        detect: [ :each |
            (groups at: each) includes: aChannelName ]
        ifNone: [ ^ nil ].

    overrides := channelSettings
        at: aChannelName
        ifAbsent: [ Dictionary new ].

    ^ overrides
        at: aKey
        ifAbsent: [
            (groupSettings at: groupName)
                at: aKey
                ifAbsent: [ nil ]
        ]
]

{ #category : 'as yet unclassified' }
AIAYouTubeConfiguration >> visibleEpisodes: episodeIds forChannel: aChannelName [
    "Return at most the configured number of episodes.
    The input is assumed to be sorted newest first."

    | limit |

    limit := self latestFor: aChannelName.
    limit ifNil: [ limit := 15 ].

    ^ episodeIds first: (limit min: episodeIds size)
]
