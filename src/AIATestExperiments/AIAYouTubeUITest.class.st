Class {
	#name : 'AIAYouTubeUITest',
	#superclass : 'TestCase',
	#category : 'AIATestExperiments-AIAYouTube-Tests',
	#package : 'AIATestExperiments',
	#tag : 'AIAYouTube-Tests'
}

{ #category : 'support' }
AIAYouTubeUITest >> makeGroupsMultipleIn: ui [
    "Exercise group behavior before production switches the list to multiple selection.
    Reinstall the selection handler if the selection mode had to be replaced."
    ui testGroupList isMultipleSelection ifFalse: [
        ui testGroupList beMultipleSelection.
        ui channelTypeChangeAction ]
]

{ #category : 'tests' }
AIAYouTubeUITest >> testActualBackgroundSchedulingUsesSelectedGroups [
    | ui done |
    ui := AIAYouTubeUIBackgroundTestSpy new.
    done := Semaphore new.
    ui propertyAt: #backgroundDone put: done.
    ui testGroupList selectItems: #('SciFi' 'AI').
    ui channelUpdateSelectedGroupsButton click.
    ui testGroupList selectItems: #('News').
    self deny: (done waitTimeoutSeconds: 5).
    self assert: (ui propertyAt: #backgroundChannels) equals: #(ChannelC ChannelA ChannelB)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testAddingGroupKeepsDisplayedChannelSelection [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    ui testGroupList selectItem: 'AI'.
    ui testChannelList selectItem: #ChannelA.
    ui testGroupList selectItem: 'SciFi'.
    self assert: ui testGroupList selectedItems asArray equals: #('AI' 'SciFi').
    self assert: ui testChannelList items asArray equals: #(ChannelA ChannelB).
    self assert: ui testChannelList selectedItem equals: #ChannelA
]

{ #category : 'tests' }
AIAYouTubeUITest >> testButtonUpdatesChannelsFromAllSelectedGroups [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItems: #('SciFi' 'AI').
    ui channelUpdateSelectedGroupsButton click.
    self assert: ui legacyUpdateCalls equals: 0.
    self assert: ui startedUpdates size equals: 1.
    self assert: ui startedUpdates first asSet equals: #(ChannelA ChannelB ChannelC) asSet.
    self deny: (ui startedUpdates first includes: #ChannelD)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testButtonUpdatesOnlyOneSelectedGroup [
    | ui button |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItem: 'AI'.
    button := ui channelUpdateSelectedGroupsButton.
    self assert: button label equals: 'Update Selected'.
    button click.
    self assert: ui confirmationCalls equals: 1.
    self assert: ui legacyUpdateCalls equals: 0.
    self assert: ui startedUpdates size equals: 1.
    self assert: ui startedUpdates first equals: #(ChannelA ChannelB)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testCancelledConfirmationStartsNoUpdate [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItems: #('AI' 'SciFi').
    ui confirmAnswer: false.
    ui channelUpdateSelectedGroupsButton click.
    self assert: ui confirmationCalls equals: 1.
    self assert: ui legacyUpdateCalls equals: 0.
    self assert: ui startedUpdates isEmpty
]

{ #category : 'tests' }
AIAYouTubeUITest >> testClearingGroupsClearsDisplayedChannels [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItem: 'AI'.
    self assert: ui testChannelList items asArray equals: #(ChannelA ChannelB).
    ui testGroupList unselectAll.
    self assert: ui testChannelList items isEmpty.
    self assert: ui testEpisodeList items isEmpty
]

{ #category : 'tests' }
AIAYouTubeUITest >> testEmptyJobDoesNotDispatch [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    Job disableDuring: [ ui channelUpdateGroupsJob: #() ].
    self assert: ui handledChannels isEmpty
]

{ #category : 'tests' }
AIAYouTubeUITest >> testFirstSelectedGroupAloneIsDisplayed [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItems: #('SciFi' 'AI').
    self assert: ui testChannelList items asArray equals: #(ChannelC).
    ui testGroupList unselectItem: 'SciFi'.
    self assert: ui testChannelList items asArray equals: #(ChannelA ChannelB)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testGroupContextMenuUpdatesSelectedGroups [
    | ui item |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItems: #('AI' 'SciFi').
    item := ui channelTypeContextMenu menuGroups first menuItems first.
    self assert: item name equals: 'Update Selected'.
    item action value.
    self assert: ui legacyUpdateCalls equals: 0.
    self assert: ui startedUpdates size equals: 1.
    self assert: ui startedUpdates first asSet equals: #(ChannelA ChannelB ChannelC) asSet
]

{ #category : 'tests' }
AIAYouTubeUITest >> testGroupContextMenuWithNoSelectionStartsNoUpdate [
    | ui item |
    ui := AIAYouTubeUITestSpy new.
    item := ui channelTypeContextMenu menuGroups first menuItems first.
    item action value.
    self assert: ui confirmationCalls equals: 0.
    self assert: ui legacyUpdateCalls equals: 0.
    self assert: ui startedUpdates isEmpty
]

{ #category : 'tests' }
AIAYouTubeUITest >> testGroupListSupportsMultipleSelection [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self assert: ui testGroupList isMultipleSelection.
    ui testGroupList selectItems: #('SciFi' 'AI').
    self assert: ui testGroupList selectedItems asArray equals: #('SciFi' 'AI')
]

{ #category : 'tests' }
AIAYouTubeUITest >> testIndividualChannelMenuStillUsesIndividualAction [
    | ui item |
    ui := AIAYouTubeUITestSpy new.
    ui testGroupList selectItem: 'AI'.
    ui testChannelList selectItem: #ChannelA.
    item := ui channelContextMenu menuGroups first menuItems first.
    item action value.
    self assert: (ui propertyAt: #individualUpdateCalls ifAbsent: [ 0 ]) equals: 1.
    self assert: ui startedUpdates isEmpty
]

{ #category : 'tests' }
AIAYouTubeUITest >> testJobDispatchesExactlyCapturedChannels [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    ui testGroupList selectItems: #('SciFi' 'AI').
    ui channelUpdateSelectedGroupsButton click.
    ui testGroupList selectItems: #('News').
    Job disableDuring: [ ui channelUpdateGroupsJob: ui startedUpdates first ].
    self assert: ui handledChannels asArray equals: #(ChannelC ChannelA ChannelB).
    self deny: (ui handledChannels includes: #ChannelD)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testJobInterruptionStopsBeforeNextChannel [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    ui interruptAfterFirst.
    Job disableDuring: [ ui channelUpdateGroupsJob: #(ChannelA ChannelB ChannelC) ].
    self assert: ui handledChannels asArray equals: #(ChannelA)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testNoGroupsSelectedStartsNoUpdate [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    ui channelUpdateSelectedGroupsButton click.
    self assert: ui confirmationCalls equals: 0.
    self assert: ui legacyUpdateCalls equals: 0.
    self assert: ui startedUpdates isEmpty
]

{ #category : 'tests' }
AIAYouTubeUITest >> testReloadPreservesChannelInFirstGroup [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    ui testGroupList selectItems: #('AI' 'SciFi').
    ui testChannelList selectItem: #ChannelB.
    ui reloadAllYouTube.
    self assert: ui testGroupList selectedItems asArray equals: #('AI' 'SciFi').
    self assert: ui testChannelList selectedItem equals: #ChannelB
]

{ #category : 'tests' }
AIAYouTubeUITest >> testReloadPreservesMultipleGroupSelection [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItems: #('SciFi' 'AI').
    ui reloadAllYouTube.
    self assert: ui testGroupList selectedItems asArray equals: #('SciFi' 'AI').
    self assert: ui testChannelList items asArray equals: #(ChannelC)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testResolutionDeduplicatesChannelsAndIgnoresMissingGroups [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self assert: (ui channelsForSelectedGroups: #('AI' 'Missing' 'AI' 'SciFi'))
        equals: #(ChannelA ChannelB ChannelC)
]

{ #category : 'tests' }
AIAYouTubeUITest >> testUpdateUsesCapturedGroupsAfterSelectionChanges [
    | ui |
    ui := AIAYouTubeUITestSpy new.
    self makeGroupsMultipleIn: ui.
    ui testGroupList selectItems: #('AI' 'SciFi').
    ui channelUpdateSelectedGroupsButton click.
    ui testGroupList selectItems: #('News').
    self assert: ui startedUpdates size equals: 1.
    self assert: ui startedUpdates first asSet equals: #(ChannelA ChannelB ChannelC) asSet.
    self deny: (ui startedUpdates first includes: #ChannelD)
]
