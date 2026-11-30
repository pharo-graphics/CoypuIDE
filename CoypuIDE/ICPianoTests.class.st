Class {
	#name : 'ICPianoTests',
	#superclass : 'TestCase',
	#category : 'CoypuIDE-PianoKeyboard',
	#package : 'CoypuIDE',
	#tag : 'PianoKeyboard'
}

{ #category : 'tests' }
ICPianoTests >> testBlackKeysPlayAccidentals [

	| keyboard blacks |
	keyboard := ICPianoKeyboardElement new.
	blacks := keyboard children select: [ :each | each isKindOf: ICPianoBlackNoteElement ].
	self assert: blacks size equals: 30.
	self assert: (blacks allSatisfy: [ :each | keyboard isBlackKey: each noteNumber ])
]

{ #category : 'tests' }
ICPianoTests >> testComputerKeysLightTheKeyOfTheirNote [
	"initializeComputerKeyboardVisualEvents toggles sortedNotes at: midiNote - (lowestNote - 1)"

	| keyboard sortedNotes |
	keyboard := ICPianoKeyboardElement new.
	sortedNotes := keyboard sortedNotes.
	ICPianoKeyboardElement computerKeysToMIDINN valuesDo: [ :midiNote |
		self
			assert: (sortedNotes at: midiNote - (keyboard lowestNote - 1)) noteNumber
			equals: midiNote ]
]

{ #category : 'tests' }
ICPianoTests >> testKeyboardCoversMidiNotesFromLowestToHighest [

	| keyboard |
	keyboard := ICPianoKeyboardElement new.
	self
		assert: (keyboard sortedNotes collect: [ :each | each noteNumber ]) asArray
		equals: (keyboard lowestNote to: keyboard highestNote) asArray
]

{ #category : 'tests' }
ICPianoTests >> testMouseDownPressesKeyAndCallsBack [

	| downs ups savedDown savedUp keyboard key |
	downs := OrderedCollection new.
	ups := OrderedCollection new.
	savedDown := ICPianoNoteElement callbackDown.
	savedUp := ICPianoNoteElement callbackUp.
	[
	ICPianoNoteElement
		callbackDown: [ :note | downs add: note ];
		callbackUp: [ :note | ups add: note ].
	keyboard := ICPianoKeyboardElement new.
	key := keyboard sortedNotes first.
	BlSpace simulate: keyboard during: [
		key eventSimulator mouseDown.
		self assert: key isPressed.
		self assert: downs asArray equals: { key noteNumber }.
		key eventSimulator mouseUp ].
	self deny: key isPressed.
	self assert: ups asArray equals: { key noteNumber }.
	self assert: key background paint color equals: key bgColor ] ensure: [
		ICPianoNoteElement
			callbackDown: savedDown;
			callbackUp: savedUp ]
]

{ #category : 'tests' }
ICPianoTests >> testWhiteKeysPlayNaturalNotes [

	| keyboard whites |
	keyboard := ICPianoKeyboardElement new.
	whites := keyboard children select: [ :each | each isKindOf: ICPianoWhiteNoteElement ].
	self assert: whites size equals: 43.
	self assert: (whites noneSatisfy: [ :each | keyboard isBlackKey: each noteNumber ])
]
