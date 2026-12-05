Class {
	#name : 'AilienOCRStub',
	#superclass : 'AilienOCR',
	#classInstVars : [
		'reloadEnabled',
		'pdfFolder',
		'downloadCount'
	],
	#category : 'AIActions-Tests-AIApi-Tests',
	#package : 'AIActions-Tests',
	#tag : 'AIApi-Tests'
}

{ #category : 'as yet unclassified' }
AilienOCRStub class >> download: url to: pdfReference [
    downloadCount := downloadCount + 1.
    pdfReference writeStreamDo: [ :stream |
        stream nextPutAll: 'Downloaded text' ]
]

{ #category : 'accessing' }
AilienOCRStub class >> downloadCount [
    ^ downloadCount
]

{ #category : 'as yet unclassified' }
AilienOCRStub class >> pdfFolder [
    ^ pdfFolder
]

{ #category : 'actions' }
AilienOCRStub class >> reload [
    ^ reloadEnabled = true
]

{ #category : 'as yet unclassified' }
AilienOCRStub class >> reload: aBoolean [
    reloadEnabled := aBoolean
]

{ #category : 'initialization' }
AilienOCRStub class >> resetForFolder: aFolder [
    pdfFolder := aFolder.
    reloadEnabled := false.
    downloadCount := 0
]

{ #category : 'OCR' }
AilienOCRStub >> textFromPDF: aFileReference [
    ^ aFileReference contents
]
