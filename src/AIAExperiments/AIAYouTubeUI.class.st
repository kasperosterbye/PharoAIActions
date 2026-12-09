Class {
	#name : 'AIAYouTubeUI',
	#superclass : 'SpPresenter',
	#instVars : [
		'channelTypeList',
		'channelList',
		'episodeList',
		'descriptionText',
		'episodeDetail'
	],
	#classInstVars : [
		'episodeUpdateLimit'
	],
	#category : 'AIAExperiments-YouTube',
	#package : 'AIAExperiments',
	#tag : 'YouTube'
}

{ #category : 'accessing' }
AIAYouTubeUI class >> channelDictionary [
	"Returns the directory path for storing YouTube channel data"
    ^ '/Users/kasper/D/YouTube/'
]

{ #category : 'accessing - structure variables' }
AIAYouTubeUI class >> channels [
	^ self channelsFromFile
]

{ #category : 'accessing - structure variables' }
AIAYouTubeUI class >> channelsFromFile [
    | file configuration |

    file := (self channelDictionary , 'channels.txt')
        asFileReference.

    configuration := AIAYouTubeConfiguration
        fromString: file contents.

    ^ configuration channelGroups
]

{ #category : 'accessing - structure variables' }
AIAYouTubeUI class >> channelsManualOnly [
	"Channels marked with % are not included in Update All"
	^ ((self channelDictionary , 'channels.txt') asFileReference contents lines
		select: [ :line | line beginsWith: '% ' ])
		collect: [ :line | (line allButFirst: 2) asSymbol ]


]

{ #category : 'accessing - structure variables' }
AIAYouTubeUI class >> channelsToAutoUpdate [
    | all |

    all := OrderedCollection new.

    self channels do: [ :group |
        all addAll: group value ].

    ^ all
]

{ #category : 'accessing' }
AIAYouTubeUI class >> directoryForChannel: channel [
	| group |
	channel = ''
		ifTrue: [ ^ self channelDictionary, 'Misc/Misc/']
		ifFalse:[
				group := (self channels
				detect: [ :each | each value includes: channel ]) key.
				^ self channelDictionary, group, '/', channel, '/']
]

{ #category : 'examples' }
AIAYouTubeUI class >> ensureXMLParser [
	
	(Smalltalk globals includesKey: #XMLDOMParser) ifTrue: [ ^ self ].
	
	Metacello new
  		baseline: 'XMLParser';
  		repository: 'github://pharo-contributions/XML-XMLParser/src';
  		load.
]

{ #category : 'accessing' }
AIAYouTubeUI class >> episodeUpdateLimit [
	episodeUpdateLimit ifNil: [ episodeUpdateLimit := 2 ].
	^ episodeUpdateLimit 
]

{ #category : 'accessing' }
AIAYouTubeUI class >> episodeUpdateLimit: newLimit [
	"episodeUpdateLimit := 2"
	episodeUpdateLimit := newLimit 
]

{ #category : 'hooks' }
AIAYouTubeUI class >> groupFor: aHandle [
self channels do: [ :assoc |
(assoc value includes: aHandle asSymbol)
ifTrue: [ ^ assoc key ] ].
self error: 'Unknown channel: ' , aHandle asString
]

{ #category : 'examples' }
AIAYouTubeUI class >> new [ 
	self ensureXMLParser.
	^ super new
]

{ #category : 'instance creation' }
AIAYouTubeUI class >> open [
	"Open the YouTube browser UI."
	
	<example>
	^ self new open
]

{ #category : 'channel' }
AIAYouTubeUI >> channelChangeAction [
    channelList contextMenu: [ self channelContextMenu ].

    channelList whenSelectionChangedDo: [ :selection |
        | selected |
        selected := selection selectedItem.
        selected ifNotNil: [
            self showChannel: selected ] ].

    channelList whenActivatedDo: [ :selection |
        self channelUpdateSelected ]
]

{ #category : 'channel' }
AIAYouTubeUI >> channelClassFor: aChannel [
	"dr is currently not used"
	^ (aChannel asString beginsWith: 'dr_')
		ifTrue: [ AIAdrChannel ]
		ifFalse: [ AIAYouTubeChannel ]
]

{ #category : 'channel' }
AIAYouTubeUI >> channelContextMenu [
    ^ self newMenu
        addItem: [ :item |
            item
                name: 'Update channel (double-click)';
                description: 'Fetch the latest episodes for the selected channel';
                icon: (self iconNamed: #smallUpdate);
                action: [ self channelUpdateSelected ] ];
        addItem: [ :item |
            item
                name: 'Reload channel list';
                description: 'Reload the channel configuration from channels.txt';
                icon: (self iconNamed: #smallLoadProject);
                action: [ self reloadAllYouTube ] ];
        yourself
]

{ #category : 'channel' }
AIAYouTubeUI >> channelStartUpdate: channels [
    | snapshot |
    snapshot := channels asArray copy.
    snapshot ifEmpty: [ ^ self ].
    [ self channelUpdateGroupsJob: snapshot ]
        forkAt: Processor userBackgroundPriority
        named: 'Update selected channel groups'
]

{ #category : 'channel' }
AIAYouTubeUI >> channelTypeChangeAction [
    channelTypeList contextMenu: [ self channelTypeContextMenu ].

    channelTypeList whenSelectionChangedDo: [ :selection |
        | selected previous |
        selected := selection selectedItem.
        previous := self propertyAt: #displayedChannelGroup ifAbsent: [ nil ].
        selected = previous ifFalse: [
            self propertyAt: #displayedChannelGroup put: selected.
            selected
                ifNil: [ self clearChannelDisplay ]
                ifNotNil: [ self showChannelsForType: selected ] ] ]
]

{ #category : 'channel' }
AIAYouTubeUI >> channelTypeContextMenu [
    ^ self newMenu
        addItem: [ :item |
            item
                name: 'Update Selected';
                description: 'Update channels in the selected groups';
                icon: (self iconNamed: #smallUpdate);
                action: [ self channelUpdateSelectedGroups ] ];
        addItem: [ :item |
            item
                name: 'Reload configuration';
                description: 'Reload channel groups and channel names from channels.txt';
                icon: (self iconNamed: #smallLoadProject);
                action: [ self reloadAllYouTube ] ];
        yourself
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateAll [
    "Ask for confirmation before updating all channels."

    (self confirm:
        'Updating all channels may take several minutes.
Do you want to continue?')
        ifFalse: [ ^ self ].

    [ self channelUpdateAllJob ]
        forkAt: Processor userBackgroundPriority
        named: 'Update all channels'
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateAllButton [
    "Compatibility for callers of the old button factory."
    ^ self channelUpdateSelectedGroupsButton
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateAllJob [
	| channels |
	channels := self class channelsToAutoUpdate.
	[ :job |
		job interruptBlock: [
			self window title: 'YouTube Browser'.
			^ self ].
		channels withIndexDo: [ :handle :index |
			job
				title: 'Updating channel: ' , handle asString , ' (' , index asString
						, ' of ' , channels size asString , ')';
				progress: (index - 1) / channels size.
			(self channelClassFor: handle) new channelUpdate: handle ].
		job progress: 1 ] asJob run.
	self window title: 'YouTube Browser'.
	self showChannel: channelList selectedItem
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateGroupsJob: channels [
    "Update the captured channels sequentially. Cancellation takes effect between channels."
    | cancelled |
    channels ifEmpty: [ ^ self ].
    cancelled := false.
    [
        [ :job |
            job interruptBlock: [ cancelled := true ].
            channels withIndexDo: [ :handle :index |
                cancelled ifTrue: [ ^ self ].
                job
                    progress: (index - 1) / channels size
                    title: 'Updating channel: ', handle asString, ' (',
                        index asString, ' of ', channels size asString, ')'.
                self channelUpdateHandle: handle ].
            job progress: 1
        ] asJob run
    ] ensure: [
        UIManager default defer: [
            self withWindowDo: [ :window | window title: 'YouTube Browser' ].
            channelList selectedItem ifNotNil: [ :selected |
                self showChannel: selected ] ] ]
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateHandle: handle [
    (self channelClassFor: handle) new channelUpdate: handle
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateSelected [
    | selected |

    selected := channelList selectedItem.
    selected ifNil: [ ^ self ].

    [
        self window title: 'Updating: ', selected.

        (self channelClassFor: selected) new
            channelUpdate: selected.

        self window title: 'YouTube Browser'.
        self showChannel: selected
    ] forkAt: Processor userBackgroundPriority
      named: 'Channel update: ', selected
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateSelectedGroups [
    "Capture the selected groups and their channels before starting a background job."
    | groups channels |
    groups := channelTypeList selectedItems asArray copy.
    groups ifEmpty: [ ^ self ].
    channels := self channelsForSelectedGroups: groups.
    channels ifEmpty: [ ^ self ].
    (self confirm: 'Updating channels in the selected groups may take several minutes.
Do you want to continue?') ifFalse: [ ^ self ].
    self channelStartUpdate: channels
]

{ #category : 'channel' }
AIAYouTubeUI >> channelUpdateSelectedGroupsButton [
    ^ self newButton
        label: 'Update Selected';
        help: 'Update channels in the selected groups';
        action: [ self channelUpdateSelectedGroups ];
        yourself
]

{ #category : 'channel' }
AIAYouTubeUI >> channelsForSelectedGroups: groupNames [
    "Resolve a snapshot of group names to channels, without updating a channel twice."
    | groups channels seen |
    groups := self class channels asOrderedDictionary.
    channels := OrderedCollection new.
    seen := Set new.
    groupNames do: [ :groupName |
        (groups at: groupName ifAbsent: [ #() ]) do: [ :handle |
            (seen includes: handle) ifFalse: [
                seen add: handle.
                channels add: handle ] ] ].
    ^ channels asArray
]

{ #category : 'channel' }
AIAYouTubeUI >> clearChannelDisplay [
    channelList items: #().
    descriptionText text: ''.
    episodeList items: #().
    episodeDetail text: ''
]

{ #category : 'layout' }
AIAYouTubeUI >> defaultLayout [
    | topPanel leftPanel rightPanel |

    topPanel := SpPanedLayout newVertical
        add: (SpPanedLayout newHorizontal
            add: (SpBoxLayout newVertical
                add: channelTypeList;
                add: (SpBoxLayout newHorizontal
                    add: self channelUpdateSelectedGroupsButton expand: false;
                    add: self reloadAllYouTubeButton expand: false;
                    add: self episodeUpdateLimitButton expand: false));
            add: channelList;
            yourself);
        add: descriptionText;
        positionOfSlider: 200;
        yourself.

    leftPanel := SpPanedLayout newVertical
        add: topPanel;
        add: episodeList;
        yourself.

    rightPanel := SpBoxLayout newVertical
        add: episodeDetail;
        add: (SpBoxLayout newHorizontal
            add: self episodeLoadButton expand: false;
            add: self episodeReloadButton expand: false;
            yourself)
            expand: false;
        yourself.

    ^ SpPanedLayout newHorizontal
        add: leftPanel;
        add: rightPanel;
        yourself
]

{ #category : 'misc' }
AIAYouTubeUI >> descriptionFor: aChannelHandle [
	| path file |
	path := (self class directoryForChannel: aChannelHandle)
		, 'description.txt'.
	file := File named: path.
	^ file exists
		ifTrue: [ file readStream contents asString ]
		ifFalse: [ 'Not loaded yet' ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeChangeAction [
    "Configure episode selection, keyboard shortcuts, context menu, and activation."

    episodeList contextMenu: [ self episodeContextMenu ].

    episodeList bindKeyCombination: $r command asKeyCombination
        toAction: [ self episodeToggleRead ].

    episodeList bindKeyCombination: $s command asKeyCombination
        toAction: [
            self episodeGenerateSummary:
                episodeDetail text asString ].

    episodeList bindKeyCombination: $l command asKeyCombination
        toAction: [ self episodeReloadSelected ].

    episodeList whenSelectionChangedDo: [ :selection |
        | selected |
        selected := selection selectedItems.
        selected ifNotNil: [
            self showEpisodes: selected ] ].

    episodeList display: [ :episodeId |
        self episodeTitleFor: episodeId
            forChannel: channelList selectedItem ].

    episodeList whenActivatedDo: [ :selection |
        self episodeOpenSelected ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeContextMenu [
    "Build the episode menu, disabling actions that cannot be used."
	 "Smalltalk ui icons"

    | hasSelection hasUnread channel episode |

    hasSelection := episodeList selectedItems isNotEmpty.
    hasUnread := false.

    channel := channelList selectedItem.

    (hasSelection and: [ channel isNotNil ]) ifTrue: [
        episode := AIAYouTubeEpisode new
            channel: channel;
            yourself.

        hasUnread := episodeList selectedItems anySatisfy: [ :id |
            (episode episodeIsRead: id) not ] ].

    ^ self newMenu
        addGroup: [ :group |
            group
                addItem: [ :item |
                    item
                        name: 'Mark as read/unread';
                        description: 'Toggle the read status of all selected episodes';
                        shortcut: $r command asKeyCombination;
                        icon: (self iconNamed: #glamorousRefresh);
                        enabled: hasSelection;
                        action: [ self episodeToggleRead ] ];
                addItem: [ :item |
                    item
                        name: 'Generate AI summary';
                        description: 'Generate an AI summary of the selected episode text and mark the episodes as read';
                        shortcut: $s command asKeyCombination;
                        icon: (self iconNamed: #book);
                        enabled: hasSelection;
                        action: [
                            self episodeGenerateSummary:
                                episodeDetail text asString ] ] ];
        addGroup: [ :group |
            group
                addItem: [ :item |
                    item
                        name: 'Load missing transcripts';
                        description: 'Download missing transcripts for selected unread episodes';
                        icon: (self iconNamed: #bottom);
                        enabled: hasUnread;
                        action: [ self episodeLoadSelected ] ];
                addItem: [ :item |
                    item
                        name: 'Reload episodes';
                        description: 'Download selected unread episodes again, replacing their existing transcripts';
                        shortcut: $l command asKeyCombination;
                        icon: (self iconNamed: #refresh);
                        enabled: hasUnread;
                        action: [ self episodeReloadSelected ] ] ];
        addGroup: [ :group |
            group
                addItem: [ :item |
                    item
                        name: 'Open on YouTube/DR (double-click)';
                        description: 'Open one selected episode in Safari on YouTube or DR';
                        icon: (self iconNamed: #openFromUrl);
                        enabled: hasSelection;
                        action: [ self episodeOpenSelected ] ] ];
        yourself
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeDateFor: anEpisodeId forChannel: aChannelHandle [
	| path file lines |
	path := (self class directoryForChannel: aChannelHandle)  , '/' , anEpisodeId , '_meta.txt'.
	file := File named: path.
	file exists ifFalse: [ ^ '00000000' ].
	lines := file readStream contents asString lines.
	lines size < 5 ifTrue: [ ^ '00000000' ].
	^ lines at: 5
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeDetailFor: anEpisodeId forChannel: aChannelHandle [
	"Parse the meta file and return title, formatted date, and first paragraph."
	| details |
	details := 
		(self episodeMetaDetailFor: anEpisodeId forChannel: aChannelHandle),
		(self episodeTextDetailFor: anEpisodeId forChannel: aChannelHandle).
	^ "Microdown asRichText:" details
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeGenerateSummary: episodeText [
	"Open an AI summary and mark all selected episodes as read."

	| aiResponse episode channel |

	aiResponse := ('Please summarize the episode text I gave you, about 250 tokens in size.
		Ignore the text before "Episode contents" in your response.
		Please let your response be in the same language as the description text'
		q0: [ episodeText ]).

	AIAPresenter onText:
		(aiResponse copyReplaceAll: '$' with: '\$').

	channel := channelList selectedItem.
	channel ifNotNil: [
		episode := AIAYouTubeEpisode new
			channel: channel;
			yourself.

		episodeList selectedItems do: [ :episodeId |
			episode episodeMarkAsRead: episodeId ].

		episodeList refresh ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeLoadButton [
    ^ self newButton
        label: 'Load';
        help: 'Download missing transcripts for selected episodes';
        action: [ self episodeLoadSelected ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeLoadSelected [
    "Download missing transcripts for selected unread episodes."

    | ids channel episode |

    channel := channelList selectedItem.
    channel ifNil: [ ^ self ].

    episode := AIAYouTubeEpisode new
        channel: channel;
        yourself.

    ids := episodeList selectedItems
        reject: [ :id | episode episodeIsRead: id ].

    ids ifEmpty: [ ^ self ].

    [
        [ :job |
            ids withIndexDo: [ :id :index |
                | file |

                job
                    title: 'Loading episode ', index asString,
                        ' of ', ids size asString;
                    progress: (index - 1) / ids size.

                file := File named:
                    (episode episodePath: id), id, '.txt'.

                file exists ifFalse: [
                    [ episode episodeFetch: id ]
                        on: Error
                        do: [ :error | ]
                ]
            ].

            job progress: 1
        ] asJob run.

        UIManager default defer: [
            episodeList refresh.
            self showEpisodes: ids
        ]
    ] forkAt: Processor userBackgroundPriority
      named: 'Load YouTube episodes'
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeMetaDetailFor: anEpisodeId forChannel: aChannelHandle [
	| path file lines title date episodeId desc details |
	path := (self class directoryForChannel:aChannelHandle)  ,
		'/' , anEpisodeId , '_meta.txt'.
	file := File named: path.
	file exists ifFalse: [ ^ 'Not loaded yet' ].
	lines := file readStream contents utf8Decoded lines.
	lines size < 5 ifTrue: [ ^ 'Meta incomplete' ].
	title := '# Channel: ', aChannelHandle, String lf.
	title := title, '## Episode: ', lines first.
	date  := '> ', (self formatDate: lines fifth).
	episodeId := 'YouTube id: ''', lines third , ''''.
	desc := ' ', lines sixth.
	details := title , String lf , date , String lf , String lf , episodeId, String lf, desc.
	^ details
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeOpenSelected [
    | selected url channel raw channelName |

    selected := episodeList selectedItem.
    selected ifNil: [ ^ self ].

    channel := channelList selectedItem.
    channel ifNil: [ ^ self ].

    (channel beginsWith: 'dr_')
        ifTrue: [
            raw := self episodeRawMetaDetailFor: selected forChannel: channel.
            channelName := channel allButFirst: 3.
            url := 'https://www.dr.dk/lyd/p1/', channelName, '/', channelName, '-',
                (raw fifth first: 4), '/',
                (raw first asLowercase copyReplaceAll: ' ' with: '-'), '-', selected ]
        ifFalse: [
            url := 'https://www.youtube.com/watch?v=', selected ].

    LibC runCommand: 'open -a Safari "', url, '"'
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeRawMetaDetailFor: anEpisodeId forChannel: aChannelHandle [
	| path file |
	path := (self class directoryForChannel: aChannelHandle)  ,
		'/' , anEpisodeId , '_meta.txt'.
	file := File named: path.
	file exists ifFalse: [ ^ 'Not loaded yet' ].
	^ file readStream contents utf8Decoded lines
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeReloadButton [
    ^ self newButton
        label: 'Reload';
        help: 'Download selected episode transcripts again';
        action: [ self episodeReloadSelected ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeReloadSelected [
    "Reload selected unread episodes sequentially in a background job."

    | ids channel episode |

    channel := channelList selectedItem.
    channel ifNil: [ ^ self ].

    episode := AIAYouTubeEpisode new
        channel: channel;
        yourself.

    ids := episodeList selectedItems
        reject: [ :id | episode episodeIsRead: id ].

    ids ifEmpty: [ ^ self ].

    [
        [ :job |
            ids withIndexDo: [ :id :index |
                job
                    title: 'Reloading episode ', index asString,
                        ' of ', ids size asString;
                    progress: (index - 1) / ids size.

                [ episode episodeReload: id ]
                    on: Error
                    do: [ :error | ]
            ].

            job progress: 1
        ] asJob run.

        UIManager default defer: [
            episodeList refresh.
            self showEpisodes: ids
        ]
    ] forkAt: Processor userBackgroundPriority
      named: 'Reload YouTube episodes'
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeTextAction [
	"Bind keyboard shortcuts for generating summaries and toggling read status."

	episodeDetail bindKeyCombination: $r command asKeyCombination
		toAction: [ self episodeToggleRead ].

	episodeDetail whenSubmitDo: [ :a |
		self episodeGenerateSummary: a asString ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeTextDetailFor: anEpisodeId forChannel: aChannelHandle [
	| text file lines |
	text := (self class directoryForChannel: aChannelHandle) ,
		'/' , anEpisodeId , '.txt'.
	file := File named: text.
	file exists ifFalse: [ ^ '' ].
	lines := file readStream contents utf8Decoded.
	^ String lf, String lf, '### Episode contents', String lf, '```text', String lf, lines, String lf, '```'
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeTitleFor: anEpisodeId forChannel: aChannelHandle [
	| path file lines date title hasBeenRead |
	aChannelHandle ifNil: [ ^ anEpisodeId ].
	path :=  (self class directoryForChannel: aChannelHandle) , '/' , anEpisodeId , '_meta.txt'.
	file := File named: path.
	file exists ifFalse: [ ^ anEpisodeId ].
	lines := file readStream contents utf8Decoded lines.
	lines size < 5 ifTrue: [ ^ anEpisodeId ].
	date := self formatDate: (lines at: 5).
	title := lines first.
	hasBeenRead := lines last = 'have read: true'.
	^ hasBeenRead 
    ifTrue: [ '✓ ' , date , ' ' , title ]
    ifFalse: [ date , ' ' , title ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeToggleRead [
    | channel episode episodeId |
    channel := channelList selectedItem.
    episode := AIAYouTubeEpisode new channel: channel; yourself.
    episodeList selectionMode selectedIndexes do: [ :index |
        episodeId := episodeList items at: index.
        (episode episodeIsRead: episodeId)
            ifTrue: [ episode episodeMarkAsUnread: episodeId ]
            ifFalse: [ episode episodeMarkAsRead: episodeId ] ].
    episodeList refresh.
]

{ #category : 'episode' }
AIAYouTubeUI >> episodeUpdateLimitButton [
	^ self newDropList
		items: #(2 3 5 7 10);
		display: [ :x | x printString ];
		selectItem: self class episodeUpdateLimit;
		whenSelectedItemChangedDo: [ :newLimit | self class episodeUpdateLimit: newLimit ]
]

{ #category : 'episode' }
AIAYouTubeUI >> episodesFor: aChannelHandle [
    | dir entries dates configuration sortedEpisodes |

    aChannelHandle ifNil: [ ^ #() ].

    dir := FileReference /
        (self class directoryForChannel: aChannelHandle).

    dir exists ifFalse: [ ^ #() ].

    entries := (dir entries
        select: [ :entry |
            entry basename endsWith: '_meta.txt' ])
        collect: [ :entry |
            entry basename copyFrom: 1
                to: entry basename size - '_meta.txt' size ].

    dates := Dictionary new.

    entries do: [ :episodeId |
        dates
            at: episodeId
            put: (self episodeDateFor: episodeId
                forChannel: aChannelHandle) ].

    sortedEpisodes := entries sort: [ :a :b |
        (dates at: a) > (dates at: b) ].

    configuration := AIAYouTubeConfiguration fromString:
        ((self class channelDictionary, 'channels.txt')
            asFileReference contents).

    ^ configuration
        visibleEpisodes: sortedEpisodes
        forChannel: aChannelHandle asString
]

{ #category : 'misc' }
AIAYouTubeUI >> formatDate: aDateString [
	"Convert YYYYMMDD to DD-MM-YYYY."
	aDateString size < 8 ifTrue: [ ^ aDateString ].
	^ (aDateString copyFrom: 1 to: 4) , '-'
		, (aDateString copyFrom: 5 to: 6) , '-'
		, (aDateString copyFrom: 7 to: 8)
]

{ #category : 'initialization' }
AIAYouTubeUI >> initializePresenters [
    super initializePresenters.
    channelTypeList := self newList.
    channelTypeList beMultipleSelection.
    channelList := self newList.
    episodeList := self newList.
    episodeList beMultipleSelection.
    descriptionText := self newText.
    episodeDetail := self newText.
    channelTypeList items: self class channels asOrderedDictionary keys.

    self channelTypeChangeAction.
    self channelChangeAction.
    self episodeChangeAction.
    self episodeTextAction
]

{ #category : 'initialization' }
AIAYouTubeUI >> initializeWindow: aWindowPresenter [
	"Set the window title."
	super initializeWindow: aWindowPresenter.
	aWindowPresenter 
		title: 'YouTube Browser';
		initialExtent: 900 @ 700.
]

{ #category : 'channel' }
AIAYouTubeUI >> reloadAllYouTube [
    | selectedGroups selectedChannel availableGroups remainingGroups |
    selectedGroups := channelTypeList selectedItems asArray copy.
    selectedChannel := channelList selectedItem.

    availableGroups := self class channels asOrderedDictionary keys.
    channelTypeList items: availableGroups.
    remainingGroups := selectedGroups select: [ :group |
        availableGroups includes: group ].
    channelTypeList selectItems: remainingGroups.

    remainingGroups
        ifEmpty: [
            self propertyAt: #displayedChannelGroup put: nil.
            self clearChannelDisplay ]
        ifNotEmpty: [
            self propertyAt: #displayedChannelGroup put: remainingGroups first.
            self showChannelsForType: remainingGroups first.
            selectedChannel ifNotNil: [
                channelList selectItem: selectedChannel.
                channelList selectedItem ifNotNil: [ :channel |
                    self showChannel: channel ] ] ]
]

{ #category : 'channel' }
AIAYouTubeUI >> reloadAllYouTubeButton [
	^ self newButton
		label: 'Reload';
		help: 'Reload channels and episodes from channels.txt';
		action: [ self reloadAllYouTube ]
]

{ #category : 'misc' }
AIAYouTubeUI >> showChannel: aChannelHandle [
	aChannelHandle ifNil: [ ^ self ].
	descriptionText text: (self descriptionFor: aChannelHandle).
	episodeList items: (self episodesFor: aChannelHandle).
	episodeDetail text: ''.
]

{ #category : 'misc' }
AIAYouTubeUI >> showChannelsForType: aTypeString [
	| channels |
	aTypeString ifNil: [ ^ self ].
	"channels := AIAYouTubeChannel channels asDictionary at: aTypeString ."
	channels := self class channels asDictionary at: aTypeString .
	channelList items: channels.
	descriptionText text: ''.
	episodeList items: #().
	episodeDetail text: ''.
]

{ #category : 'misc' }
AIAYouTubeUI >> showEpisode: anEpisodeId [
	anEpisodeId ifNil: [ ^ self ].
	episodeDetail text: (self episodeDetailFor: anEpisodeId forChannel: channelList selectedItem).
]

{ #category : 'misc' }
AIAYouTubeUI >> showEpisodes: anEpisodeIdCollection [
	| combined |
	combined := anEpisodeIdCollection 
		inject: '' 
		into: [ :acc :id |
			acc , String lf, String lf,
			(self episodeDetailFor: id forChannel: channelList selectedItem) , String lf ].
	episodeDetail text: (Microdown asRichText: combined).
]
