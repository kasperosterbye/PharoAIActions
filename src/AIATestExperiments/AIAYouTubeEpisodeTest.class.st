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
AIAYouTubeEpisodeTest >> testEmptyMetadataIsNotInstalled [
    | directory temporary target |

    directory := FileSystem memory root.
    temporary := directory / 'temporary.txt'.
    target := directory / 'episode_meta.txt'.

    temporary writeStream close.

    self deny:
        (AIAYouTubeEpisode new
            episodeInstallMetadataFrom: temporary
            to: target).

    self deny: target exists
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testEmptyMetadataPreservesExistingMetadata [
    | directory temporary target |

    directory := FileSystem memory root.
    temporary := directory / 'temporary.txt'.
    target := directory / 'episode_meta.txt'.

    temporary writeStream close.

    target writeStream
        nextPutAll: 'Existing metadata';
        close.

    self deny:
        (AIAYouTubeEpisode new
            episodeInstallMetadataFrom: temporary
            to: target).

    self assert: target contents
        equals: 'Existing metadata'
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
    | directory episode file original |

    directory := FileLocator temp asFileReference / UUID new asString.
    directory ensureCreateDirectory.

    [
        episode := AIAYouTubeEpisodeTotalFailureStub new.
        episode testDirectory: directory.

        file := directory / 'test.txt'.
        original := 'Original transcript'.

        file writeStream
            nextPutAll: original;
            close.

        self
            should: [ episode episodeReload: 'test' ]
            raise: Error.

        self assert: file exists.
        self assert: file contents equals: original
    ] ensure: [ directory deleteAll ]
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
AIAYouTubeEpisodeTest >> testFetchRemovesVtt [
    | directory episode vtt |

    directory := FileLocator temp asFileReference / UUID new asString.
    directory ensureCreateDirectory.

    [
        episode := AIAYouTubeEpisodeVttStub new.
        episode directory: directory.

        vtt := directory / 'test.en-orig.vtt'.

        vtt writeStream
            nextPutAll: 'A transcript.';
            close.

        episode episodeFetch: 'test'.

        self assert: (directory / 'test.txt') exists.
        self deny: vtt exists
    ] ensure: [ directory deleteAll ]
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testFetchUnavailableEpisode [
    self assert:
        (AIAYouTubeEpisodeUnavailableStub new
            episodeFetch: 'unavailable') isNil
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
AIAYouTubeEpisodeTest >> testMembersOnlyEpisode [
    <timeout: 120>

    self assert:
        (AIAYouTubeEpisode new
            episodeGeminiTranscript: '5-7HnvLM9S4') isNil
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

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testReloadRemovesVtt [
    | directory episode vtt |

    directory := FileLocator temp asFileReference / UUID new asString.
    directory ensureCreateDirectory.

    [
        episode := AIAYouTubeEpisodeVttStub new.
        episode directory: directory.

        vtt := directory / 'test.en-orig.vtt'.

        vtt writeStream
            nextPutAll: 'A transcript.';
            close.

        episode episodeReload: 'test'.

        self assert: (directory / 'test.txt') exists.
        self deny: vtt exists
    ] ensure: [ directory deleteAll ]
]

{ #category : 'tests' }
AIAYouTubeEpisodeTest >> testReloadUnavailableEpisode [
    self assert:
        (AIAYouTubeEpisodeUnavailableStub new
            episodeReload: 'unavailable') isNil
]
