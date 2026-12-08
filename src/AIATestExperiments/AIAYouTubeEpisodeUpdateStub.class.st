Class {
	#name : 'AIAYouTubeEpisodeUpdateStub',
	#superclass : 'AIAYouTubeEpisodeReloadStub',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'stubbing' }
AIAYouTubeEpisodeUpdateStub >> episodeMeta: episodeId [
    "Simulate downloading metadata without network access."

    | file |

    file := File named:
        (self episodePath: episodeId),
        episodeId,
        '_meta.txt'.

    file writeStream
        nextPutAll: 'Metadata supplied by the test';
        close.

    ^ true
]
