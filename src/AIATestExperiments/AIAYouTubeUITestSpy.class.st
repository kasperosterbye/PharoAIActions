Class {
	#name : 'AIAYouTubeUITestSpy',
	#superclass : 'AIAYouTubeUI',
	#instVars : [
		'startedUpdates',
		'legacyUpdateCalls',
		'confirmationCalls',
		'confirmAnswer'
	],
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'test data' }
AIAYouTubeUITestSpy class >> channels [
    "A deterministic configuration independent of channels.txt."
    ^ { 'AI' -> #(ChannelA ChannelB) asOrderedCollection.
        'SciFi' -> #(ChannelC) asOrderedCollection.
        'News' -> #(ChannelD) asOrderedCollection }
]

{ #category : 'instance creation' }
AIAYouTubeUITestSpy class >> new [
    "Avoid loading XMLParser or accessing the network in tests."
    ^ self basicNew initialize
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> channelStartUpdate: channels [
    "Capture the exact work scheduled without starting a job or downloading."
    startedUpdates add: channels asArray copy
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> channelUpdateAll [
    "Prevent the old action from starting a real update during red tests."
    legacyUpdateCalls := legacyUpdateCalls + 1
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> channelUpdateHandle: handle [
    "Record real job dispatch without downloading."
    (self propertyAt: #handledChannels ifAbsentPut: [ OrderedCollection new ]) add: handle.
    (self propertyAt: #interruptAfterFirst ifAbsent: [ false ]) ifTrue: [
        Job current interrupt ]
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> channelUpdateSelected [
    "Prevent individual-channel activation from downloading."
    self propertyAt: #individualUpdateCalls put:
        ((self propertyAt: #individualUpdateCalls ifAbsent: [ 0 ]) + 1)
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> confirm: aString [
    confirmationCalls := confirmationCalls + 1.
    ^ confirmAnswer
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> confirmAnswer: aBoolean [
    confirmAnswer := aBoolean
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> confirmationCalls [
    ^ confirmationCalls
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> handledChannels [
    ^ self propertyAt: #handledChannels ifAbsent: [ #() ]
]

{ #category : 'initialization' }
AIAYouTubeUITestSpy >> initialize [
    super initialize.
    startedUpdates := OrderedCollection new.
    legacyUpdateCalls := 0.
    confirmationCalls := 0.
    confirmAnswer := true
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> interruptAfterFirst [
    self propertyAt: #interruptAfterFirst put: true
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> legacyUpdateCalls [
    ^ legacyUpdateCalls
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> showChannel: aChannel [
    "Record display requests without reading channel files."
    self propertyAt: #shownChannel put: aChannel
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> startedUpdates [
    ^ startedUpdates
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> testChannelList [
    ^ channelList
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> testEpisodeList [
    ^ episodeList
]

{ #category : 'test support' }
AIAYouTubeUITestSpy >> testGroupList [
    ^ channelTypeList
]
