Class {
	#name : 'AilienOCRTest',
	#superclass : 'TestCase',
	#instVars : [
		'testFolder'
	],
	#category : 'AIActions-Tests-AIApi-Tests',
	#package : 'AIActions-Tests',
	#tag : 'AIApi-Tests'
}

{ #category : 'running' }
AilienOCRTest >> setUp [
    super setUp.
    testFolder := FileSystem memory root.
    AilienOCRStub resetForFolder: testFolder
]

{ #category : 'running' }
AilienOCRTest >> tearDown [
    AilienOCRStub resetForFolder: nil.
    super tearDown
]

{ #category : 'tests' }
AilienOCRTest >> testDefaultPdfCreatesText [
    self write: 'Generated text' to: 'test.pdf'.

    self assert: (AilienOCRStub pdf: 'test.pdf')
        equals: 'Generated text'.
    self assert: (testFolder / 'test.txt') contents
        equals: 'Generated text'
]

{ #category : 'tests' }
AilienOCRTest >> testDefaultPdfReloadsCachedText [
    AilienOCRStub reload: true.
    self write: 'New text' to: 'test.pdf'.
    self write: 'Previous cached text' to: 'test.txt'.

    self assert: (AilienOCRStub pdf: 'test.pdf')
        equals: 'New text'.
    self assert: (testFolder / 'test.txt') contents
        equals: 'New text'
]

{ #category : 'tests' }
AilienOCRTest >> testDefaultPdfReusesCachedText [
    self write: 'Cached text' to: 'test.txt'.

    self assert: (AilienOCRStub pdf: 'test.pdf')
        equals: 'Cached text'
]

{ #category : 'tests' }
AilienOCRTest >> testMarkdownWithAnnotatedImage [
    | page image expected |
    image := Dictionary newFrom: {
        'id' -> 'img-0.jpeg'.
        'image_annotation' -> 
            '{"description":"A diagram of three objects."}' }.

    page := Dictionary newFrom: {
        'markdown' -> '![img-0.jpeg](img-0.jpeg)'.
        'images' -> { image } }.

    expected := String cr,
        '**AI-generated illustration description:** ',
        'A diagram of three objects.',
        String cr.

    self assert: (AilienOCR new markdownFromPage: page)
        equals: expected
]

{ #category : 'tests' }
AilienOCRTest >> testMarkdownWithUnannotatedImage [
    | page image |
    image := Dictionary newFrom: {
        'id' -> 'img-0.jpeg' }.

    page := Dictionary newFrom: {
        'markdown' -> '![img-0.jpeg](img-0.jpeg)'.
        'images' -> { image } }.

    self assert: (AilienOCR new markdownFromPage: page)
        equals: '![img-0.jpeg](img-0.jpeg)'
]

{ #category : 'tests' }
AilienOCRTest >> testMarkdownWithoutImages [
    | page |
    page := Dictionary newFrom: {
        'markdown' -> 'Some ordinary text' }.

    self assert: (AilienOCR new markdownFromPage: page)
        equals: 'Some ordinary text'
]

{ #category : 'tests' }
AilienOCRTest >> testPdfReloadsCachedText [
    | folder result |
    folder := FileSystem memory root.
    AilienOCRStub reload: true.

    (folder / 'test.pdf') writeStreamDo: [ :stream |
        stream nextPutAll: 'New text' ].

    (folder / 'test.txt') writeStreamDo: [ :stream |
        stream nextPutAll: 'Previous cached text' ].

    result := AilienOCRStub pdf: 'test.pdf' in: folder.

    self assert: result equals: 'New text'.
    self assert: (folder / 'test.txt') contents
        equals: 'New text'
]

{ #category : 'OCR' }
AilienOCRTest >> testPdfReusesCachedText [
    | folder result |
    folder := FileSystem memory root.
    AilienOCRStub reload: false.

    (folder / 'test.txt') writeStreamDo: [ :stream |
        stream nextPutAll: 'Cached text' ].

    result := AilienOCRStub pdf: 'test.pdf' in: folder.

    self assert: result equals: 'Cached text'
]

{ #category : 'OCR' }
AilienOCRTest >> testPdfWithoutCachedText [
    | folder result |
    folder := FileSystem memory root.
    AilienOCRStub reload: false.

    (folder / 'test.pdf') writeStreamDo: [ :stream |
        stream nextPutAll: 'Generated text' ].

    result := AilienOCRStub pdf: 'test.pdf' in: folder.

    self assert: result equals: 'Generated text'.
    self assert: (folder / 'test.txt') contents
        equals: 'Generated text'
]

{ #category : 'tests' }
AilienOCRTest >> testWebPdfDownloadsMissingPdf [
    self assert:
        (AilienOCRStub webpdf: 'https://example.invalid/test.pdf')
        equals: 'Downloaded text'.
    self assert: AilienOCRStub downloadCount equals: 1.
    self assert: (testFolder / 'test.pdf') isFile.
    self assert: (testFolder / 'test.txt') contents
        equals: 'Downloaded text'
]

{ #category : 'tests' }
AilienOCRTest >> testWebPdfReloadsLocalPdf [
    AilienOCRStub reload: true.
    self write: 'New text' to: 'test.pdf'.
    self write: 'Previous cached text' to: 'test.txt'.

    self assert:
        (AilienOCRStub webpdf: 'https://example.invalid/test.pdf')
        equals: 'New text'.
    self assert: AilienOCRStub downloadCount equals: 0.
    self assert: (testFolder / 'test.txt') contents
        equals: 'New text'
]

{ #category : 'tests' }
AilienOCRTest >> testWebPdfReloadsMissingPdf [
    AilienOCRStub reload: true.
    self write: 'Previous cached text' to: 'test.txt'.

    self assert:
        (AilienOCRStub webpdf: 'https://example.invalid/test.pdf')
        equals: 'Downloaded text'.
    self assert: AilienOCRStub downloadCount equals: 1.
    self assert: (testFolder / 'test.txt') contents
        equals: 'Downloaded text'
]

{ #category : 'tests' }
AilienOCRTest >> testWebPdfReusesCachedText [
    self write: 'Cached text' to: 'test.txt'.

    self assert:
        (AilienOCRStub webpdf: 'https://example.invalid/test.pdf')
        equals: 'Cached text'.
    self assert: AilienOCRStub downloadCount equals: 0.
    self deny: (testFolder / 'test.pdf') exists
]

{ #category : 'tests' }
AilienOCRTest >> testWebPdfUsesLocalPdf [
    self write: 'Local PDF text' to: 'test.pdf'.

    self assert:
        (AilienOCRStub webpdf: 'https://example.invalid/test.pdf')
        equals: 'Local PDF text'.
    self assert: AilienOCRStub downloadCount equals: 0.
    self assert: (testFolder / 'test.txt') contents
        equals: 'Local PDF text'
]

{ #category : 'writing' }
AilienOCRTest >> write: aString to: aFileName [
    (testFolder / aFileName) writeStreamDo: [ :stream |
        stream nextPutAll: aString ]
]
