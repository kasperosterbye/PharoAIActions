Class {
	#name : 'AIAYouTubeEpisodeReloadStub',
	#superclass : 'AIAYouTubeEpisode',
	#instVars : [
		'testDirectory'
	],
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeReloadStub >> episodeMeta: episodeId [
    "Metadata is already provided by the test."
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeReloadStub >> episodePath: episodeId [
    ^ testDirectory fullName, '/'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeReloadStub >> episodeTranscriptWithFallback: episodeId [
    ^ 'Replacement transcript supplied by the test'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeReloadStub >> testDirectory: aDirectory [
    testDirectory := aDirectory
]
