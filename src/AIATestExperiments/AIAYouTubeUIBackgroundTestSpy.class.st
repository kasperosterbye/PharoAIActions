Class {
	#name : 'AIAYouTubeUIBackgroundTestSpy',
	#superclass : 'AIAYouTubeUITestSpy',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'test support' }
AIAYouTubeUIBackgroundTestSpy >> channelStartUpdate: channels [
    "Exercise the real background scheduling while stubbing the job itself."
    (AIAYouTubeUI >> #channelStartUpdate:)
        valueWithReceiver: self arguments: { channels }
]

{ #category : 'test support' }
AIAYouTubeUIBackgroundTestSpy >> channelUpdateGroupsJob: channels [
    self propertyAt: #backgroundChannels put: channels asArray copy.
    (self propertyAt: #backgroundDone) signal
]
