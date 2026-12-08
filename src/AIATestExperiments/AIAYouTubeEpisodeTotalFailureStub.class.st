Class {
	#name : 'AIAYouTubeEpisodeTotalFailureStub',
	#superclass : 'AIAYouTubeEpisodeFallbackStub',
	#instVars : [
		'testDirectory'
	],
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeTotalFailureStub >> episodeGeminiTranscript: episodeId [
    "Simulate a Gemini transcription failure."

    self error: 'Simulated Gemini failure'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeTotalFailureStub >> episodePath: episodeId [
    testDirectory ifNil: [
        ^ super episodePath: episodeId ].

    ^ testDirectory fullName, '/'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeTotalFailureStub >> testDirectory: aDirectory [
    testDirectory := aDirectory
]
