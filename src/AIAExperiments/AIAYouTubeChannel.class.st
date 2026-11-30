"
# Class Comment for AIAYouTubeChannel

## Purpose and Role in the System

The `AIAYouTubeChannel` class is designed to facilitate the management and retrieval of YouTube channel data, particularly focusing on episode IDs and channel descriptions. It serves as a bridge between the local file system and YouTube, enabling the storage and retrieval of channel-specific information such as episode IDs and descriptions. This class is particularly useful for applications that need to interact with YouTube content programmatically, such as automated content aggregation, analysis, or archiving.

## Main Collaborators or Dependencies

The `AIAYouTubeChannel` class collaborates with several external tools and libraries:

1. **yt-dlp**: A command-line program used to download videos and extract metadata from YouTube. It is employed to fetch episode IDs and channel descriptions.
2. **LibC**: A library used to run shell commands, which is necessary for executing `yt-dlp` commands.
3. **File System**: The class interacts with the local file system to store and retrieve channel data, ensuring that the data is persisted between sessions.

## Important Invariants or Design Constraints

1. **Directory Structure**: The class assumes a specific directory structure for storing channel data. The root directory is defined by the `channelDictionary` method, and each channel's data is stored in a subdirectory named after the channel handle.
2. **File Naming**: Channel descriptions are stored in a file named `description.txt` within each channel's directory. This ensures consistency in file naming and location.
3. **Data Integrity**: The class ensures that the data fetched from YouTube is cleaned and stored in a consistent format. This includes removing non-ASCII characters to avoid encoding issues.

## Illustrative Usage Examples

### Example 1: Fetching Episode IDs

```smalltalk
| channelHandle episodeIds |
channelHandle := #TLDRnewsEU.
episodeIds := AIAYouTubeChannel new channelEpisodeIds: channelHandle count: 10.
Transcript show: episodeIds.
```

This example demonstrates how to fetch the IDs of the latest 10 episodes from the YouTube channel `TLDRnewsEU`. The `channelEpisodeIds:count:` method is used to retrieve the episode IDs, which are then printed to the transcript.

### Example 2: Ensuring Channel Data is Stored Locally

```smalltalk
| channelHandle |
channelHandle := #TLDRnewsEU.
AIAYouTubeChannel new channelBuildInFileSystem: channelHandle.
```

This example shows how to ensure that the local file system contains the necessary directory and description file for the YouTube channel `TLDRnewsEU`. The `channelBuildInFileSystem:` method handles the creation of the directory and the fetching and storage of the channel description.

By providing these detailed examples, users can understand how to effectively utilise the `AIAYouTubeChannel` class in their applications.
"
Class {
	#name : 'AIAYouTubeChannel',
	#superclass : 'Object',
	#category : 'AIAExperiments-YouTube',
	#package : 'AIAExperiments',
	#tag : 'YouTube'
}

{ #category : 'accessing' }
AIAYouTubeChannel class >> episodeFetch: youtube [
    "AIAYouTube episodeFetch: 'https://www.youtube.com/watch?v=jrP7buPo2yA&t=87s'"
    | episodeId |
    episodeId := youtube.
    (episodeId first: 'https:' size) = 'https:'
        ifTrue: [ | vPos |
            vPos := (youtube indexOfSubCollection: 'v=' startingAt: 1) + 2.
            episodeId := youtube copyFrom: vPos to: vPos + 10 ].
    ^ self new episodeFetch: episodeId

]

{ #category : 'accessing' }
AIAYouTubeChannel class >> transcriptLanguages [ 
	^ { 'en'. 'fr'. 'es'. 'pt' }
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelApplyRetentionIn: directory forChannel: channelHandle configuration: configuration [
    "Move episodes exceeding the retention limit to Trash."

    | files |

    files := self
        channelExcessFilesIn: directory
        forChannel: channelHandle
        configuration: configuration.

    self channelMoveFilesToTrash: files
]

{ #category : 'channel' }
AIAYouTubeChannel >> channelBuildInFileSystem: channelHandle [
	"Ensures the directory and description file for a specified YouTube channel exist, creating them if necessary."
	self channelEnsureDirectory: channelHandle.
	self channelEnsureDescription: channelHandle.
]

{ #category : 'channel' }
AIAYouTubeChannel >> channelDirectory: channelHandle [
	"Should delete this comment"
	"Returns the directory path for the specified channel handle."
	^ AIAYouTubeUI directoryForChannel: channelHandle
]

{ #category : 'yt-dlp' }
AIAYouTubeChannel >> channelEnsureDescription: channelHandle [
	"Ensures the channel description file exists, creating it if necessary."

	| path command raw |
	path := (AIAYouTubeUI directoryForChannel: channelHandle ), '/description.txt'.
	command := 'yt-dlp -I 0 --print "playlist:description" "https://www.youtube.com/@' , 
		channelHandle , '" > /tmp/yt_channel.txt'.
	LibC runCommand: command.
	raw := (File named: '/tmp/yt_channel.txt') readStream contents asString.
	raw := raw select: [ :char | char asciiValue < 128 ].
	(File named: path) writeStream
		<< '### @' << channelHandle  << String lf << raw;
		close
]

{ #category : 'channel' }
AIAYouTubeChannel >> channelEnsureDirectory: channelHandle [
	"Ensures the directory for the specified channel handle exists, creating it if necessary."
	| dir |
	dir := AIAYouTubeUI directoryForChannel: channelHandle.
	(File named: dir) exists ifFalse: [ 
		LibC runCommand: 'mkdir -p "' , dir , '"' ]
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelEpisodeDate: episodeId inDirectory: directory [
    "Read the publication date from the episode metadata."

    | file lines |

    file := directory / (episodeId, '_meta.txt').

    file exists ifFalse: [ ^ '00000000' ].

    lines := file contents lines.

    lines size < 5 ifTrue: [ ^ '00000000' ].

    ^ lines at: 5
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelEpisodeFiles: episodeId inDirectory: directory [
    "Return existing metadata, transcript and subtitle files."

    | files subtitles |

    directory exists ifFalse: [ ^ #() ].

    files := {
        directory / (episodeId, '_meta.txt').
        directory / (episodeId, '.txt')
    }.

    subtitles := (directory entries
        select: [ :entry |
            (entry basename beginsWith: episodeId, '.')
                and: [ entry basename endsWith: '.vtt' ] ])
        collect: [ :entry |
            directory / entry basename ].

    ^ (files, subtitles) select: [ :file | file exists ]
]

{ #category : 'yt-dlp' }
AIAYouTubeChannel >> channelEpisodeIds: channelHandle [
	"Returns a collection of episode IDs for a specified YouTube channel, limited to a specified count."
	| yt  result |
	yt := 'yt-dlp --flat-playlist --playlist-end ', AIAYouTubeUI episodeUpdateLimit asString,
      ' --print "%(id)s" "https://www.youtube.com/@', channelHandle, '/videos" > /tmp/yt_ids.txt'.
	LibC runCommand: yt.
	result := (File named: '/tmp/yt_ids.txt') readStream contents asString lines.
	^ {channelHandle. result}
]

{ #category : 'channel' }
AIAYouTubeChannel >> channelEpisodesOnDisk: channelHandle [
	"Return a collection of episode IDs already downloaded for this channel."
	| dir |
	channelHandle ifNil: [ ^ #() ].
	dir := FileReference / (AIAYouTubeUI directoryForChannel: channelHandle).
	dir exists ifFalse: [ ^ #() ].
	^ (dir entries
		select: [ :entry | entry basename endsWith: '_meta.txt' ])
		collect: [ :entry | entry basename copyFrom: 1 to: entry basename size - '_meta.txt' size ]
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelEpisodesSortedIn: directory [
    "Return episode IDs sorted by publication date, newest first."

    | episodeIds dates |

    directory exists ifFalse: [ ^ #() ].

    episodeIds := (directory entries
        select: [ :entry |
            entry basename endsWith: '_meta.txt' ])
        collect: [ :entry |
            entry basename allButLast: '_meta.txt' size ].

    dates := Dictionary new.

    episodeIds do: [ :id |
        dates
            at: id
            put: (self
                channelEpisodeDate: id
                inDirectory: directory) ].

    ^ self
        channelSortEpisodeIds: episodeIds
        usingDates: dates
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelExcessEpisodeIds: episodeIds forChannel: channelHandle configuration: configuration [
    "Return episodes exceeding this channel's retention limit.
    Episode IDs must be sorted newest first."

    ^ self
        channelExcessEpisodeIds: episodeIds
        keeping: (configuration latestFor: channelHandle asString)
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelExcessEpisodeIds: episodeIds keeping: limit [
    "Return episodes exceeding the retention limit.
    Episode IDs must be sorted newest first.
    Nil means unlimited retention."

    limit ifNil: [ ^ #() ].

    ^ episodeIds allButFirst: (limit min: episodeIds size)
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelExcessFilesIn: directory forChannel: channelHandle configuration: configuration [
    "Return existing files exceeding the configured retention limit."

    | sortedIds excessIds |

    sortedIds := self channelEpisodesSortedIn: directory.

    excessIds := self
        channelExcessEpisodeIds: sortedIds
        forChannel: channelHandle
        configuration: configuration.

    ^ excessIds flatCollect: [ :episodeId |
        self
            channelEpisodeFiles: episodeId
            inDirectory: directory ]
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelMoveFilesToTrash: files [
    "Move existing files to the YouTube Trash directory."

    | trash target |

    files isEmpty ifTrue: [ ^ self ].

    trash := (AIAYouTubeUI channelDictionary, 'Trash')
        asFileReference.

    trash ensureCreateDirectory.

    files do: [ :file |
        file exists ifTrue: [
            target := trash / file basename.

            target exists ifTrue: [
                self error: 'File already exists in Trash: ',
                    target fullName ].

            file moveTo: target
        ]
    ]
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelSortEpisodeIds: episodeIds usingDates: dates [
    "Sort episode IDs by publication date, newest first."

    ^ episodeIds sorted: [ :a :b |
        (dates at: a) > (dates at: b) ]
]

{ #category : 'channel' }
AIAYouTubeChannel >> channelUpdate: channelHandle [
    "Update episodes, then apply the configured retention policy."

    | configuration automatic result youtubeIds episode file directory |

    file := (AIAYouTubeUI channelDictionary, 'channels.txt')
        asFileReference.

    configuration := AIAYouTubeConfiguration
        fromString: file contents.

    automatic := configuration
        automaticallyDownloadEpisodesFor: channelHandle asString.

    self channelBuildInFileSystem: channelHandle.

    result := self channelEpisodeIds: channelHandle.

    youtubeIds := result second reject: [ :id |
        id trimBoth isEmpty ].

    youtubeIds isEmpty ifTrue: [ ^ self ].

    episode := AIAYouTubeEpisode new.
    episode channel: channelHandle.

    [ :job |
        youtubeIds withIndexDo: [ :id :index |
            job
                title: 'Updating ', channelHandle asString,
                    ' (', index asString, ' of ',
                    youtubeIds size asString, ')';
                progress: (index - 1) / youtubeIds size.

            self
                channelUpdateEpisode: id
                using: episode
                downloadTranscript: automatic
        ].

        job progress: 1
    ] asJob run.

    directory := (self channelDirectory: channelHandle)
        asFileReference.

    self
        channelApplyRetentionIn: directory
        forChannel: channelHandle
        configuration: configuration
]

{ #category : 'as yet unclassified' }
AIAYouTubeChannel >> channelUpdateEpisode: episodeId using: anEpisode downloadTranscript: automatic [
    | metadataFile transcriptFile directory |

    directory := anEpisode episodePath: episodeId.

    metadataFile := File named:
        directory, episodeId, '_meta.txt'.

    transcriptFile := File named:
        directory, episodeId, '.txt'.

    metadataFile exists ifFalse: [
        anEpisode episodeMeta: episodeId ].

    (automatic and: [ transcriptFile exists not ]) ifTrue: [
        anEpisode episodeFetch: episodeId ]
]
