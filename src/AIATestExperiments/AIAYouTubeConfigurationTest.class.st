Class {
	#name : 'AIAYouTubeConfigurationTest',
	#superclass : 'TestCase',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testAutomaticEpisodeDownload [
    | configuration |

    configuration := AIAYouTubeConfiguration fromString: '
# Subscriptions
@ episodes: automatic

- HouseofEl

# SciFi
@ episodes: manual

- SciFiChannel
- SpecialChannel @ episodes: automatic

# Misc
- MiscChannel
'.

    self assert:
        (configuration automaticallyDownloadEpisodesFor: 'HouseofEl').

    self deny:
        (configuration automaticallyDownloadEpisodesFor: 'SciFiChannel').

    self assert:
        (configuration automaticallyDownloadEpisodesFor: 'SpecialChannel').

    self assert:
        (configuration automaticallyDownloadEpisodesFor: 'MiscChannel')
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testChannelGroupsForUI [
    | configuration result |

    configuration := AIAYouTubeConfiguration fromString: '
# AI
@ latest: 5
- kiraa_ai
- BrendanDell

This is a comment.
% OldChannel

# SciFi
@ episodes: manual
- ChannelA
'.

    result := configuration channelGroups.

    self
        assert: result asArray
        equals: {
            'AI' -> #(kiraa_ai BrendanDell) asOrderedCollection .
            'SciFi' -> #(ChannelA) asOrderedCollection 
        }
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testChannelInheritsGroupLatest [
    | configuration |

    configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 10

- ChannelA
- ChannelB
'.

    self
        assert: (configuration latestFor: 'ChannelA')
        equals: 10.

    self
        assert: (configuration latestFor: 'ChannelB')
        equals: 10
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testChannelOverridesGroupLatest [
    | configuration |

    configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 10

- ChannelA
- ChannelB @ latest: 25
'.

    self
        assert: (configuration latestFor: 'ChannelA')
        equals: 10.

    self
        assert: (configuration latestFor: 'ChannelB')
        equals: 25.

    self
        assert: (configuration channelsInGroup: 'SciFi') asArray
        equals: #('ChannelA' 'ChannelB')
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testEpisodeSettingInheritanceAndOverride [
    | configuration |

    configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 10
@ episodes: manual

- ChannelA
- ChannelB @ episodes: automatic
'.

    self
        assert: (configuration episodesFor: 'ChannelA')
        equals: 'manual'.

    self
        assert: (configuration episodesFor: 'ChannelB')
        equals: 'automatic'
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testParseMultipleGroupSettings [
    | configuration settings |

    configuration := AIAYouTubeConfiguration fromString: '
# SciFi
@ latest: 10
@ transcripts: manual

- ChannelA
- ChannelB
'.

    settings := configuration groupSettings at: 'SciFi'.

    self assert: (settings at: #latest) equals: 10.
    self assert: (settings at: #transcripts) equals: 'manual'
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testParseSimpleGroup [
    | configuration |

    configuration := AIAYouTubeConfiguration fromString: '
# SciFi
- ChannelA
- ChannelB
'.

    self assert: configuration groups size equals: 1.
    self assert: configuration groups first equals: 'SciFi'.

    self
        assert: (configuration channelsInGroup: 'SciFi') asArray
        equals: #('ChannelA' 'ChannelB')
]

{ #category : 'tests' }
AIAYouTubeConfigurationTest >> testVisibleEpisodes [
    | configuration episodes |

    configuration := AIAYouTubeConfiguration fromString: '
# Subscriptions
@ latest: 7

- HouseofEl @ latest: 5
- HouseofEl-AI

# AI
- kiraa_ai
'.

    episodes := (1 to: 20) collect: [ :each |
        each asString
    ].

    self
        assert: (configuration
            visibleEpisodes: episodes
            forChannel: 'HouseofEl') asArray
        equals: #('1' '2' '3' '4' '5').

    self
        assert: (configuration
            visibleEpisodes: episodes
            forChannel: 'HouseofEl-AI') size
        equals: 7.

    self
        assert: (configuration
            visibleEpisodes: episodes
            forChannel: 'kiraa_ai') size
        equals: 15
]
