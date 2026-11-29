Class {
	#name : 'AIAYouTubeEpisodeTest',
	#superclass : 'TestCase',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testBothTranscriptionMethodsFail [
    "An error must propagate if both transcription methods fail."

    | episode |

    episode := AIAYouTubeEpisodeTotalFailureStub new.

    self
        should: [
            episode episodeTranscriptWithFallback: 'test123' ]
        raise: Error
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testEpisodeDownloadVtt [
    "Download subtitles from a real YouTube video."

    | episode path |

    episode := AIAYouTubeEpisode new.
    episode channel: 'SabineHossenfelder'.

    path := episode episodeDownloadVtt: 'jrP7buPo2yA'.

    self assert: (File named: path) exists.
    self assert:
        ((episode episodeTranscript: 'jrP7buPo2yA')
            isNotEmpty).
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testEpisodeFetch [
    "Fetch an episode and save its transcript without network access."

    | episode episodeId directory path file |

    directory := FileSystem disk workingDirectory
        / ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        episodeId := 'test123'.

        episode := AIAYouTubeEpisodeReloadStub new.
        episode testDirectory: directory.

        path := episode episodeFetch: episodeId.
        file := File named: path.

        self assert: file exists.

        self
            assert: file readStream contents utf8Decoded
            equals: 'Replacement transcript supplied by the test'

    ] ensure: [
        directory deleteAll
    ]
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testEpisodeIdExtractsVideoIdBeforeDispatch [
    "The class-side episodeId: API should pass the video ID, not the URL, to both operations."

    | url episode |

    url := 'https://www.youtube.com/watch?v=jrP7buPo2yA&t=87s'.
    episode := AIAYouTubeEpisodeDispatchSpy episodeId: url.

    self
        assert: (episode instVarNamed: #fetchedId)
        equals: 'jrP7buPo2yA'.
    self
        assert: (episode instVarNamed: #metadataId)
        equals: 'jrP7buPo2yA'
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testEpisodeTextFromVtt [
    "Subtitle lines should be joined into sentences.
    Timestamps, tags and consecutive duplicates are removed."

    | vtt result |

    vtt := String lf join: {
        'WEBVTT'.
        ''.
        '00:00:01.000 --> 00:00:03.000'.
        '<c>Hello</c>'.
        ''.
        '00:00:03.000 --> 00:00:05.000'.
        '<c>world.</c>'.
        ''.
        '00:00:05.000 --> 00:00:07.000'.
        '<c>world.</c>'.
        ''.
        '00:00:07.000 --> 00:00:09.000'.
        '<c>This is a test.</c>' }.

    result := AIAYouTubeEpisode new episodeTextFromVtt: vtt.

    self assert: result equals:
        'Hello world.', String lf, 'This is a test.'
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testEpisodeTextRemovesHtmlEntities [
    | vtt result |

    vtt := String lf join: {
        'WEBVTT'.
        ''.
        '00:00:01.000 --> 00:00:03.000'.
        '&gt;&gt; Hello everyone.'.
        ''.
        '00:00:03.000 --> 00:00:05.000'.
        '&amp;gt; Welcome back.' }.

    result := AIAYouTubeEpisode new episodeTextFromVtt: vtt.

    self assert: result equals:
        'Hello everyone.', String lf, 'Welcome back.'
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testFailedReloadPreservesTranscript [
    "A failed reload must not overwrite an existing transcript."

    | episode path file original |

    episode := AIAYouTubeEpisodeTotalFailureStub new.
    episode channel: 'SabineHossenfelder'.

    path := (episode episodePath: 'jrP7buPo2yA'),
        'jrP7buPo2yA.txt'.

    file := File named: path.

    self assert: file exists.

    original := file readStream contents.

    self
        should: [
            episode episodeReload: 'jrP7buPo2yA' ]
        raise: Error.

    self
        assert: file readStream contents
        equals: original
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testFallsBackToAutomaticSubtitles [
    "Try automatic subtitles when manual subtitles are unavailable."

    | episode |

    episode := AIAYouTubeEpisodeDownloadStub new.
    episode availableLanguage: 'en-orig'.

    episode episodeDownloadVtt: 'test123'.

    self
        assert: episode attempts asArray
        equals: #(('en' false) ('en-orig' true)).

    self
        assert: (episode instVarNamed: #language)
        equals: 'en-orig'
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testGeminiFallback [
    "Gemini should be used when YouTube subtitles fail."

    | episode result |

    episode := AIAYouTubeEpisodeFallbackStub new.

    result := episode
        episodeTranscriptWithFallback: 'test123'.

    self
        assert: result
        equals: 'Transcript supplied by Gemini'
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testManualAndAutomaticEpisodeDownload [
    | channel episode directory episodeId metadataFile transcriptFile |

    directory := FileSystem disk workingDirectory
        / ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        episodeId := 'test123'.

        metadataFile := directory / (episodeId, '_meta.txt').
        transcriptFile := directory / (episodeId, '.txt').

        metadataFile writeStreamDo: [ :stream |
            stream nextPutAll: 'Test metadata' ].

        episode := AIAYouTubeEpisodeReloadStub new.
        episode testDirectory: directory.

        channel := AIAYouTubeChannel new.

        channel
            channelUpdateEpisode: episodeId
            using: episode
            downloadTranscript: false.

        self assert: metadataFile exists.
        self deny: transcriptFile exists.

        channel
            channelUpdateEpisode: episodeId
            using: episode
            downloadTranscript: true.

        self assert: transcriptFile exists.

        self
            assert: transcriptFile contents
            equals: 'Replacement transcript supplied by the test'

    ] ensure: [
        directory deleteAll
    ]
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testNewEpisodeDownloadPolicies [
    | channel episode directory |

    directory := FileSystem disk workingDirectory
        / ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        episode := AIAYouTubeEpisodeUpdateStub new.
        episode testDirectory: directory.

        channel := AIAYouTubeChannel new.

        channel
            channelUpdateEpisode: 'manual123'
            using: episode
            downloadTranscript: false.

        self assert:
            (directory / 'manual123_meta.txt') exists.

        self deny:
            (directory / 'manual123.txt') exists.

        channel
            channelUpdateEpisode: 'automatic123'
            using: episode
            downloadTranscript: true.

        self assert:
            (directory / 'automatic123_meta.txt') exists.

        self assert:
            (directory / 'automatic123.txt') exists

    ] ensure: [
        directory deleteAll
    ]
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testNoSubtitlesAvailable [
    "Both subtitle types must be attempted before reporting failure."

    | episode |

    episode := AIAYouTubeEpisodeDownloadStub new.

    self
        should: [
            episode episodeDownloadVtt: 'test123' ]
        raise: Error.

    self
        assert: episode attempts asArray
        equals: #(('en' false) ('en-orig' true))
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testPrefersManualSubtitles [
    "Manual English subtitles must have priority."

    | episode |

    episode := AIAYouTubeEpisodeDownloadStub new.
    episode availableLanguage: 'en'.

    episode episodeDownloadVtt: 'test123'.

    self
        assert: episode attempts asArray
        equals: #(('en' false)).

    self
        assert: (episode instVarNamed: #language)
        equals: 'en'
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testReloadPreservesReadState [
    "Reloading must preserve the episode's read state
    without accessing YouTube or Gemini."

    | episode episodeId directory metadataFile |

    directory := FileSystem disk workingDirectory
        / ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        episodeId := 'test123'.

        metadataFile := directory / (episodeId, '_meta.txt').

        metadataFile writeStreamDo: [ :stream |
            stream
                nextPutAll: 'Test episode';
                lf;
                nextPutAll: 'Test channel';
                lf;
                nextPutAll: episodeId;
                lf;
                nextPutAll: '120';
                lf;
                nextPutAll: '20261128';
                lf;
                nextPutAll: 'Test description'
        ].

        episode := AIAYouTubeEpisodeReloadStub new.
        episode testDirectory: directory.

        episode episodeMarkAsRead: episodeId.

        self assert: (episode episodeIsRead: episodeId).

        episode episodeReload: episodeId.

        self assert: (episode episodeIsRead: episodeId).

        self assert:
            (directory / (episodeId, '.txt')) exists

    ] ensure: [
        directory deleteAll
    ]
]
