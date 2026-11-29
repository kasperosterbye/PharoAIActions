Class {
	#name : 'AIAYouTubeEpisodeDispatchSpy',
	#superclass : 'AIAYouTubeEpisode',
	#instVars : [
		'fetchedId',
		'metadataId'
	],
	#category : 'AIATestExperiments',
	#package : 'AIATestExperiments'
}

{ #category : 'testing' }
AIAYouTubeEpisodeDispatchSpy >> episodeFetch: anEpisodeId [
    fetchedId := anEpisodeId.
    ^ self
]

{ #category : 'testing' }
AIAYouTubeEpisodeDispatchSpy >> episodeMeta: anEpisodeId [
    metadataId := anEpisodeId.
    ^ self
]
