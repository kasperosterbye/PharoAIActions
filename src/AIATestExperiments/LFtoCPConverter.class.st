Class {
	#name : 'LFtoCPConverter',
	#superclass : 'Object',
	#category : 'AIATestExperiments',
	#package : 'AIATestExperiments'
}

{ #category : 'misc' }
LFtoCPConverter class >> normalizeLineEndingsIn: aClass [

    "Replace LF and CRLF with CR in method source code."
    | count |
    count := 0.

    { aClass. aClass class } do: [ :behavior |
        behavior methods asArray do: [ :method |
            | source normalized |
            source := method sourceCode.

            normalized := (source
                copyReplaceAll: String crlf with: String cr)
                copyReplaceAll: String lf with: String cr.

            source = normalized ifFalse: [
                behavior
                    compile: normalized
                    classified: method protocolName.
                count := count + 1 ] ] ].

    ^ count
]
