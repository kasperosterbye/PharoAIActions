Class {
	#name : 'AIAYouTubeEpisodeFallbackStub',
	#superclass : 'AIAYouTubeEpisode',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeFallbackStub >> episodeDownloadVtt: episodeId [
    "Simulate a YouTube subtitle download failure."

    self error: 'Simulated YouTube failure'
]

{ #category : 'stubbing' }
AIAYouTubeEpisodeFallbackStub >> episodeGeminiTranscript: episodeId [
    "Simulate successful Gemini transcription."

    ^ 'Transcript supplied by Gemini'
]
