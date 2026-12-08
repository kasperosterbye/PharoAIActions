Class {
	#name : 'AIAYouTubeEpisodeUnavailableStub',
	#superclass : 'AIAYouTubeEpisode',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeUnavailableStub >> episodePath: episodeId [
    self error: 'File access should not occur'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeUnavailableStub >> episodeTranscriptWithFallback: episodeId [
    ^ nil
]
