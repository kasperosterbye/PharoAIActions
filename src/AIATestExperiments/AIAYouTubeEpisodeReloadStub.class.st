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

{ #category : 'accessing' }
AIAYouTubeEpisodeReloadStub >> episodeMeta: episodeId [
    "Metadata is already provided by the test."
]

{ #category : 'accessing' }
AIAYouTubeEpisodeReloadStub >> episodePath: episodeId [
    ^ testDirectory fullName, '/'
]

{ #category : 'accessing' }
AIAYouTubeEpisodeReloadStub >> episodeTranscriptWithFallback: episodeId [
    ^ 'Replacement transcript supplied by the test'
]

{ #category : 'accessing' }
AIAYouTubeEpisodeReloadStub >> testDirectory: aDirectory [
    testDirectory := aDirectory
]
