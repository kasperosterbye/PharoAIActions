Class {
	#name : 'AIAYouTubeEpisodeDownloadStub',
	#superclass : 'AIAYouTubeEpisode',
	#instVars : [
		'availableLanguage',
		'attempts'
	],
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeDownloadStub >> attempts [
    ^ attempts
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeDownloadStub >> availableLanguage: aString [
    availableLanguage := aString
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeDownloadStub >> episodeTryDownloadVtt: episodeId language: lang automatic: isAutomatic [
    "Record the language and subtitle type.
    Simulate subtitle availability."

    attempts add: { lang. isAutomatic }.

    ^ lang = availableLanguage
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeDownloadStub >> initialize [
    super initialize.
    availableLanguage := nil.
    attempts := OrderedCollection new
]
