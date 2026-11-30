Extension { #name : 'BlElement' }

{ #category : '*CoypuIDE' }
BlElement >> connectToOSCServer [
	"Answer an OSCServer (not yet listening) that sets the value of the child whose inputText is the last part of the OSC address"

	| callback |
	callback := [ :address :value |
	            (address notNil and: [ value notNil ]) ifTrue: [
		            | name |
		            name := (address findBetweenSubstrings: '/') last.
		            (self children
			             detect: [ :el | (el respondsTo: #inputText) and: [ el inputText = name ] ]
			             ifNone: [ nil ]) ifNotNil: [ :foundElement | foundElement setValue: value ] ] ].
	^ OSCServer new messageCalback: callback
]

{ #category : '*CoypuIDE' }
BlElement >> fromDictionary: aDictionary [
	"creates a UI element from a Dictionary"

	| widgetDictionary |
	widgetDictionary := Dictionary new
		                    add: #hslider -> #ICDarkKnob3;
		                    add: #button -> #ICOnOffButton.

	^ (self class environment at:
		   (widgetDictionary at: (aDictionary at: #type))) fromDictionary:
		  aDictionary
]

{ #category : '*CoypuIDE' }
BlElement >> fromDictionary: aDictionary forDsp: aDsp [
	"creates a UI element from a Dictionary. Buttons and checkboxes are ICPadButtons:
	knob-sized squares, so they share the knob grid of a DSP UI without leaving holes"

	| widgetDictionary |
	widgetDictionary := Dictionary new.
	widgetDictionary
		add: #hslider -> #ICDarkKnob3;
		add: #vslider -> #ICDarkKnob3;
		add: #button -> #ICPadButton;
		add: #hbargraph -> #ICValueDisplay;
		add: #nentry -> #ICNentry;
		add: #vbargraph -> #ICValueDisplay;
		add: #checkbox -> #ICPadButton.
	^ (self class environment at: (widgetDictionary at: (aDictionary at: #type))) fromDictionary: aDictionary forDsp: aDsp
]

{ #category : '*CoypuIDE' }
BlElement >> removeGateAndFreqElement [

"remove button and knob labeled freq and gate from a Phauso UI"
| childToRemove |
childToRemove := self children select: [ :l | (l inputText = 'freq') or: (l inputText = 'gate')  ].
childToRemove do: [ :e | self removeChild: e ]
]
