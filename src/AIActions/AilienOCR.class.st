"
A synchronous adapter for Mistral's PDF OCR, voice listing and speech-generation services.

## PDF processing

- `pdf:` processes a local PDF in the default directory.
- `pdf:in:` processes a local PDF in a specified directory.
- `webpdf:` processes a remote PDF, downloading it only when needed and not already available locally.

## Caching and reloading

By default, existing text files are reused. Setting reload to true forces OCR processing again. This is particularly useful when Mistral releases an improved OCR model and existing text files need updating.

Caching is based on filenames rather than document contents or URLs.

## OCR

PDF processing includes AI-generated textual descriptions of illustrations when available.

## Specialisation and testing

The methods `reload`, `pdfFolder`, `download:to:` and `textFromPDF:` can be overridden to support alternative configurations and testing without network access.

## Limitations

API credentials are obtained through `MistralApi esug`. The default directory and audio playback are platform-specific. API requests are synchronous and have no explicit retry policy.
"
Class {
	#name : 'AilienOCR',
	#superclass : 'Object',
	#category : 'AIActions-AIApi',
	#package : 'AIActions',
	#tag : 'AIApi'
}

{ #category : 'private' }
AilienOCR class >> download: url to: pdfReference [
    ZnClient new
        url: url;
        enforceHttpSuccess: true;
        downloadTo: pdfReference
]

{ #category : 'public' }
AilienOCR class >> pdf: aFileName [
    ^ self pdf: aFileName in: self pdfFolder
]

{ #category : 'public' }
AilienOCR class >> pdf: aFileName in: folderFile [
    ^ self new
        pdf: aFileName
        in: folderFile
        downloadFrom: nil
]

{ #category : 'private' }
AilienOCR class >> pdfFolder [
    ^ '/Users/kasper/downloads' asFileReference
]

{ #category : 'private' }
AilienOCR class >> reload [
	^ true.
	"^false"
]

{ #category : 'public' }
AilienOCR class >> webpdf: webAddress [
    ^ self new webpdf: webAddress
]

{ #category : 'private' }
AilienOCR >> getSignedUrl: fileId [
	"Retrieves a signed URL for the specified file ID with a 1-hour expiry"
    | response parsed |
    response := ZnClient new
        url: 'https://api.mistral.ai/v1/files/', fileId, '/url?expiry=1';
        headerAt: 'Authorization' put: MistralApi esug;
        get;
        contents.
    parsed := STONJSON fromString: response.
    ^ parsed at: 'url'
]

{ #category : 'private' }
AilienOCR >> illustrationSchema [
    ^ Dictionary newFrom: {
        'type' -> 'object'.
        'properties' -> (Dictionary newFrom: {
            'description' -> (Dictionary newFrom: {
                'type' -> 'string'.
                'description' -> 'Describe the illustration for a reader who cannot see it. Explain its structure, labels, relationships, and significant information. Do not invent missing details.' }) }).
        'required' -> #('description').
        'additionalProperties' -> false }
]

{ #category : 'private' }
AilienOCR >> markdownFromPage: page [
    | markdown |
    markdown := page at: 'markdown'.

    (page at: 'images' ifAbsent: [ #() ]) do: [ :image |
        | annotation description imageId placeholder |
        annotation := image at: 'image_annotation'
            ifAbsent: [ nil ].

        annotation ifNotNil: [
            description := (STONJSON fromString: annotation)
                at: 'description'.
            imageId := image at: 'id'.
            placeholder := '![', imageId, '](', imageId, ')'.

            markdown := markdown
                copyReplaceAll: placeholder
                with: (String cr,
                    '**AI-generated illustration description:** ',
                    description, String cr) ] ].

    ^ markdown
]

{ #category : 'private' }
AilienOCR >> ocrFile: fileId [
    "Extract text from a PDF, including textual descriptions of illustrations."

    | response |
    response := self ocrResponseFor:
        (self getSignedUrl: fileId).

    ^ ((response at: 'pages') collect: [ :page |
        self markdownFromPage: page ]) joinUsing: String cr
]

{ #category : 'private' }
AilienOCR >> ocrRequestFor: signedUrl [
    ^ Dictionary newFrom: {
        'model' -> 'mistral-ocr-latest'.
        'document' -> (Dictionary newFrom: {
            'type' -> 'document_url'.
            'document_url' -> signedUrl }).
        'include_image_base64' -> false.
        'bbox_annotation_format' -> (Dictionary newFrom: {
            'type' -> 'json_schema'.
            'json_schema' -> (Dictionary newFrom: {
                'name' -> 'illustration'.
                'strict' -> true.
                'schema' -> self illustrationSchema }) }) }
]

{ #category : 'private' }
AilienOCR >> ocrResponseFor: signedUrl [
    | response |
    response := ZnClient new
        url: 'https://api.mistral.ai/v1/ocr';
        headerAt: 'Authorization' put: MistralApi esug;
        entity: (ZnEntity json:
            (STONJSON toString: (self ocrRequestFor: signedUrl)));
        post;
        contents.

    ^ STONJSON fromString: response
]

{ #category : 'private' }
AilienOCR >> pdf: aFileName in: folderFile downloadFrom: url [
    | folder fileReference text outputReference |
    folder := folderFile asFileReference.
    fileReference := folder / aFileName.
    outputReference := folder /
        (aFileName copyReplaceAll: '.pdf' with: '.txt').

    (outputReference isFile and: [ self class reload not ])
        ifTrue: [ ^ outputReference contents ].

    url ifNotNil: [
        fileReference isFile ifFalse: [
            self class download: url to: fileReference ] ].

    text := self textFromPDF: fileReference.

    outputReference ensureDelete.
    outputReference writeStreamDo: [ :stream |
        stream nextPutAll: text ].

    ^ text
]

{ #category : 'private' }
AilienOCR >> speakText: aString [
    | response parsed audioData tempFile |
    response := ZnClient new
        url: 'https://api.mistral.ai/v1/audio/speech';
        headerAt: 'Authorization' put: MistralApi esug;
        entity: (ZnEntity json: (STONJSON toString: (Dictionary newFrom: {
            'model' -> 'voxtral-mini-tts-2603'. 
            'input' -> aString.
            'voice_id' -> 'gb_jane_sarcasm'.
            'response_format' -> 'mp3' })));
        post;
        contents.
    parsed := STONJSON fromString: response.
    audioData := ZnBase64Encoder new decode: (parsed at: 'audio_data').
    tempFile := '/Users/kasper/downloads' asFileReference / 'ailient-speech.mp3'.
    tempFile binaryWriteStreamDo: [ :s | s nextPutAll: audioData asByteArray ].
    LibC system: 'afplay -r 1.7 ', tempFile fullName
]

{ #category : 'private' }
AilienOCR >> textFromPDF: aFileReference [
	"Extracts text from a PDF file using the AilienOCR API."
    | fileId |
    fileId := self uploadFile: aFileReference.
    ^ self ocrFile: fileId
]

{ #category : 'private' }
AilienOCR >> uploadFile: aFileReference [
	"Uploads a PDF file to the AilienOCR API for OCR processing"
    | entity part response parsed |
    part := ZnMimePart 
        fieldName: 'file' 
        fileName: aFileReference basename 
        entity: (ZnEntity 
		    with: aFileReference binaryReadStream contents
    		type: (ZnMimeType fromString: 'application/pdf')).
    entity := ZnMultiPartFormDataEntity new.
    entity 
        addPart: part;
        addPart: (ZnMimePart fieldName: 'purpose' value: 'ocr').
    response := ZnClient new
        url: 'https://api.mistral.ai/v1/files';
        headerAt: 'Authorization' put: MistralApi esug;
        entity: entity;
        post;
        contents.
    parsed := STONJSON fromString: response.
    ^ parsed at: 'id'
]

{ #category : 'private' }
AilienOCR >> voices [
    | response |
    response := ZnClient new
        url: 'https://api.mistral.ai/v1/audio/voices';
        headerAt: 'Authorization' put: MistralApi esug;
        get;
        contents.
    ^ (STONJSON fromString: response) at: 'items'
]

{ #category : 'private' }
AilienOCR >> webpdf: webAddress [
    | url segments fileName |
    url := webAddress asZnUrl.
    segments := url pathSegments.

    segments isEmpty ifTrue: [
        self error: 'The URL must include a PDF filename' ].

    fileName := segments last.

    ((fileName endsWith: '.pdf') and: [
        (fileName includes: $/) not ])
        ifFalse: [
            self error: 'The URL must include a PDF filename ending in .pdf' ].

    ^ self pdf: fileName
        in: self class pdfFolder
        downloadFrom: url
]
