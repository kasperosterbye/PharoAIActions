Class {
	#name : 'AIAYouTubeChannelTest',
	#superclass : 'TestCase',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'tests' }
AIAYouTubeChannelTest >> testApplyRetention [
    | channel directory configuration ids dates oldest trash |

    channel := AIAYouTubeChannel new.

    directory := FileSystem disk workingDirectory /
        ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    ids := {
        UUID new asString.
        UUID new asString.
        UUID new asString
    }.

    dates := #('20260101' '20260501' '20261101').

    trash := (AIAYouTubeUI channelDictionary, 'Trash')
        asFileReference.

    oldest := ids first.

    [
        1 to: ids size do: [ :index |
            | id date |

            id := ids at: index.
            date := dates at: index.

            (directory / (id, '_meta.txt'))
                writeStreamDo: [ :stream |
                    stream
                        nextPutAll: 'Title'; lf;
                        nextPutAll: 'Channel'; lf;
                        nextPutAll: id; lf;
                        nextPutAll: '120'; lf;
                        nextPutAll: date; lf ].

            (directory / (id, '.txt'))
                writeStreamDo: [ :stream |
                    stream nextPutAll: 'Transcript' ]
        ].

        configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 2
- ChannelA
'.

        channel
            channelApplyRetentionIn: directory
            forChannel: 'ChannelA'
            configuration: configuration.

        self deny: (directory / (oldest, '_meta.txt')) exists.
        self deny: (directory / (oldest, '.txt')) exists.

        self assert: (trash / (oldest, '_meta.txt')) exists.
        self assert: (trash / (oldest, '.txt')) exists.

        self assert: (directory / (ids second, '_meta.txt')) exists.
        self assert: (directory / (ids third, '_meta.txt')) exists
    ] ensure: [
        directory deleteAll.

        { oldest, '_meta.txt'. oldest, '.txt' } do: [ :name |
            | file |
            file := trash / name.
            file exists ifTrue: [ file delete ] ]
    ]
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testEpisodeDateFromMetadata [
    | channel directory file |

    channel := AIAYouTubeChannel new.

    directory := FileSystem disk workingDirectory /
        ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        file := directory / 'test123_meta.txt'.

        file writeStreamDo: [ :stream |
            stream
                nextPutAll: 'Title'; lf;
                nextPutAll: 'Channel'; lf;
                nextPutAll: 'test123'; lf;
                nextPutAll: '120'; lf;
                nextPutAll: '20261129'; lf ].

        self
            assert: (channel
                channelEpisodeDate: 'test123'
                inDirectory: directory)
            equals: '20261129'.

        self
            assert: (channel
                channelEpisodeDate: 'missing'
                inDirectory: directory)
            equals: '00000000'
    ] ensure: [
        directory deleteAll ]
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testEpisodeFiles [
    | channel directory metadata transcript subtitles result |

    channel := AIAYouTubeChannel new.
    directory := FileSystem disk workingDirectory /
        ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        metadata := directory / 'test123_meta.txt'.
        transcript := directory / 'test123.txt'.
        subtitles := directory / 'test123.en-orig.vtt'.

        metadata writeStreamDo: [ :stream |
            stream nextPutAll: 'Metadata' ].

        transcript writeStreamDo: [ :stream |
            stream nextPutAll: 'Transcript' ].

        subtitles writeStreamDo: [ :stream |
            stream nextPutAll: 'WEBVTT' ].

        result := channel
            channelEpisodeFiles: 'test123'
            inDirectory: directory.

        self
            assert: result asSet
            equals: { metadata. transcript. subtitles } asSet
    ] ensure: [
        directory deleteAll ]
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testEpisodesSortedByDate [
    | channel directory dates result |

    channel := AIAYouTubeChannel new.
    directory := FileSystem disk workingDirectory /
        ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        dates := Dictionary newFrom: {
            'A' -> '20260101'.
            'B' -> '20261120'.
            'C' -> '20260515'
        }.

        dates keysAndValuesDo: [ :id :date |
            (directory / (id, '_meta.txt'))
                writeStreamDo: [ :stream |
                    stream
                        nextPutAll: 'Title'; lf;
                        nextPutAll: 'Channel'; lf;
                        nextPutAll: id; lf;
                        nextPutAll: '120'; lf;
                        nextPutAll: date; lf ] ].

        result := channel channelEpisodesSortedIn: directory.

        self
            assert: result asArray
            equals: #('B' 'C' 'A')
    ] ensure: [
        directory deleteAll ]
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testExcessEpisodeIds [
    | channel ids |

    channel := AIAYouTubeChannel new.
    ids := #('newest' 'second' 'third' 'oldest').

    self
        assert: (channel channelExcessEpisodeIds: ids keeping: 2)
        equals: #('third' 'oldest').

    self
        assert: (channel channelExcessEpisodeIds: ids keeping: 4)
        equals: #().

    self
        assert: (channel channelExcessEpisodeIds: ids keeping: nil)
        equals: #()
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testExcessFilesForRetention [
    | channel directory configuration dates result expected |

    channel := AIAYouTubeChannel new.
    directory := FileSystem disk workingDirectory /
        ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    [
        dates := Dictionary newFrom: {
            'A' -> '20260101'.
            'B' -> '20261120'.
            'C' -> '20260515'
        }.

        dates keysAndValuesDo: [ :id :date |
            (directory / (id, '_meta.txt'))
                writeStreamDo: [ :stream |
                    stream
                        nextPutAll: 'Title'; lf;
                        nextPutAll: 'Channel'; lf;
                        nextPutAll: id; lf;
                        nextPutAll: '120'; lf;
                        nextPutAll: date; lf ].

            (directory / (id, '.txt'))
                writeStreamDo: [ :stream |
                    stream nextPutAll: 'Transcript' ] ].

        configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 2
- ChannelA
'.

        result := channel
            channelExcessFilesIn: directory
            forChannel: 'ChannelA'
            configuration: configuration.

        expected := {
            directory / 'A_meta.txt'.
            directory / 'A.txt'
        }.

        self assert: result asSet equals: expected asSet
    ] ensure: [
        directory deleteAll ]
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testMoveFilesToTrash [
    | channel directory file missing trash target name original |

    channel := AIAYouTubeChannel new.

    directory := FileSystem disk workingDirectory /
        ('AIAYouTubeTest-', UUID new asString).

    directory ensureCreateDirectory.

    name := UUID new asString, '.txt'.

    trash := (AIAYouTubeUI channelDictionary, 'Trash')
        asFileReference.

    target := trash / name.

    [
        file := directory / name.
        original := directory / name.
        missing := directory / 'missing.txt'.

        file writeStreamDo: [ :stream |
            stream nextPutAll: 'Temporary test file' ].

        channel channelMoveFilesToTrash: { file. missing }.

        self deny: original exists.
        self assert: target exists.
        self
            assert: target contents
            equals: 'Temporary test file'
    ] ensure: [
        directory deleteAll.
        target exists ifTrue: [ target delete ]
    ]
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testRetentionConfiguration [
    | channel configuration ids |

    channel := AIAYouTubeChannel new.

    configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 3
- ChannelA
- ChannelB @ latest: 2

# Smalltalk
- UKSTUG
'.

    ids := #('A' 'B' 'C' 'D' 'E').

    self
        assert: (channel
            channelExcessEpisodeIds: ids
            forChannel: 'ChannelA'
            configuration: configuration)
        equals: #('D' 'E').

    self
        assert: (channel
            channelExcessEpisodeIds: ids
            forChannel: 'ChannelB'
            configuration: configuration)
        equals: #('C' 'D' 'E').

    self
        assert: (channel
            channelExcessEpisodeIds: ids
            forChannel: 'UKSTUG'
            configuration: configuration)
        equals: #()
]

{ #category : 'tests' }
AIAYouTubeChannelTest >> testSortEpisodesByDate [
    | channel dates result |

    channel := AIAYouTubeChannel new.

    dates := Dictionary newFrom: {
        'A' -> '20260101'.
        'B' -> '20261120'.
        'C' -> '20260515'
    }.

    result := channel
        channelSortEpisodeIds: #('A' 'B' 'C')
        usingDates: dates.

    self
        assert: result asArray
        equals: #('B' 'C' 'A')
]
