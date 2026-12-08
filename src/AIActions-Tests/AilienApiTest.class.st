Class {
	#name : 'AilienApiTest',
	#superclass : 'TestCase',
	#category : 'AIActions-Tests-AIApi-Tests',
	#package : 'AIActions-Tests',
	#tag : 'AIApi-Tests'
}

{ #category : 'tests' }
AilienApiTest >> testYouTubeOtherError [
    | response |
    response := '{"error": {
        "code": 429,
        "status": "RESOURCE_EXHAUSTED"
    }}'.

    self
        should: [ GeminiApi transcriptFromResponse: response ]
        raise: Error
]

{ #category : 'tests' }
AilienApiTest >> testYouTubePermissionDenied [
    | response |
    response := '{"error": {
        "code": 403,
        "message": "The caller does not have permission",
        "status": "PERMISSION_DENIED"
    }}'.

    self assert:
        (GeminiApi transcriptFromResponse: response) isNil
]

{ #category : 'tests' }
AilienApiTest >> testYouTubeSuccessfulResponse [
    | response |
    response := '{"candidates": [{
        "content": {
            "parts": [{"text": "A transcript"}]
        }
    }]}'.

    self assert:
        (GeminiApi transcriptFromResponse: response)
        equals: 'A transcript'
]
