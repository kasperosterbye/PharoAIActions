Class {
	#name : 'AIAYouTubeEpisodeVttStub',
	#superclass : 'AIAYouTubeEpisode',
	#instVars : [
		'directory'
	],
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeVttStub >> directory: aDirectory [
    directory := aDirectory
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeVttStub >> episodeMeta: episodeId [
    ^ true
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeVttStub >> episodePath: episodeId [
    ^ directory fullName, '/'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeVttStub >> episodeTranscriptWithFallback: episodeId [
    ^ self episodeTranscript: episodeId
]
