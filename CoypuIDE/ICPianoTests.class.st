Class {
	#name : 'ICPianoTests',
	#superclass : 'TestCase',
	#instVars : [
		'keyboard',
		'downs',
		'ups'
	],
	#category : 'CoypuIDE-PianoKeyboard',
	#package : 'CoypuIDE',
	#tag : 'PianoKeyboard'
}

{ #category : 'running' }
ICPianoTests >> setUp [

	super setUp.
	downs := OrderedCollection new.
	ups := OrderedCollection new.
	keyboard := ICPianoKeyboardElement new.
	keyboard
		callbackDown: [ :note :velocity | downs add: note -> velocity ];
		callbackUp: [ :note | ups add: note ]
]

{ #category : 'tests' }
ICPianoTests >> testBlackKeysLieOnTheWhiteKeysAndWinTheHit [

	| rect |
	rect := keyboard keyRectOf: 61.
	self assert: (keyboard getNoteAtPosition: rect center) equals: 61.
	self assert: (keyboard getNoteAtPosition: rect center x @ ((keyboard keyRectOf: 60) bottom - 5)) equals: 60
]

{ #category : 'tests' }
ICPianoTests >> testBlackKeysPlayAccidentals [

	self assert: keyboard blackKeys size equals: 30.
	self assert: (keyboard blackKeys allSatisfy: [ :each | keyboard isBlackKey: each ])
]

{ #category : 'tests' }
ICPianoTests >> testCVChangeVelocity [

	keyboard computerKeyDown: KeyboardKey V name.
	self assert: keyboard computerVelocity equals: 120.
	keyboard computerKeyDown: KeyboardKey V name.
	self assert: keyboard computerVelocity equals: 127.
	8 timesRepeat: [ keyboard computerKeyDown: KeyboardKey C name ].
	self assert: keyboard computerVelocity equals: 1.
	keyboard computerKeyDown: KeyboardKey A name.
	self assert: downs first value equals: 1
]

{ #category : 'tests' }
ICPianoTests >> testComputerKeyboardFollowsAbleton [

	keyboard computerKeyDown: KeyboardKey A name.
	keyboard computerKeyDown: KeyboardKey W name.
	keyboard computerKeyDown: KeyboardKey K name.
	keyboard computerKeyDown: KeyboardKey quote name.
	self assert: (downs collect: [ :each | each key ]) asArray equals: #( 60 61 72 77 ).
	self assert: keyboard computerOctaveName equals: 'C3'
]

{ #category : 'tests' }
ICPianoTests >> testComputerKeysPlayOnceWhileRepeating [

	3 timesRepeat: [ keyboard computerKeyDown: KeyboardKey D name ].
	keyboard computerKeyUp: KeyboardKey D name.
	self assert: (downs collect: [ :each | each key ]) asArray equals: #( 64 ).
	self assert: ups asArray equals: #( 64 ).
	self deny: (keyboard isHeld: 64)
]

{ #category : 'tests' }
ICPianoTests >> testForgetsCallbacksUsingAnInvalidDSP [

	| savedDown savedUp dsp kept |
	savedDown := ICPianoNoteElement classVarNamed: #CallbackDown.
	savedUp := ICPianoNoteElement classVarNamed: #CallbackUp.
	[
	dsp := DSP new.
	kept := [ :x | x ].
	ICPianoNoteElement callbackDown: [ :x | dsp setValue: 1 parameter: 'gate' ].
	ICPianoNoteElement callbackUp: kept.
	ICPianoNoteElement forgetInvalidDSPCallbacks.
	self assert: (ICPianoNoteElement classVarNamed: #CallbackDown) isNil.
	self assert: (ICPianoNoteElement classVarNamed: #CallbackUp) identicalTo: kept ] ensure: [
			ICPianoNoteElement classVarNamed: #CallbackDown put: savedDown.
			ICPianoNoteElement classVarNamed: #CallbackUp put: savedUp ]
]

{ #category : 'tests' }
ICPianoTests >> testKeepsItsSizeInsideALayout [
	"as below the knobs of a DSP UI: a method shadowing one of BlElement (margin did) breaks the layout"

	| container |
	container := BlElement new
		             layout: BlLinearLayout vertical;
		             constraintsDo: [ :c |
			             c horizontal fitContent.
			             c vertical fitContent ];
		             addChild: keyboard;
		             yourself.
	container forceLayout.
	self assert: keyboard extent equals: keyboard preferredExtent.
	self assert: container extent equals: keyboard preferredExtent
]

{ #category : 'tests' }
ICPianoTests >> testKeyboardCoversMidiNotesFromLowestToHighest [

	self
		assert: (keyboard pianoKeys , keyboard blackKeys) asSortedCollection asArray
		equals: (keyboard lowestNote to: keyboard highestNote) asArray
]

{ #category : 'tests' }
ICPianoTests >> testLastHeldNoteSoundsAfterRelease [

	keyboard computerKeyDown: KeyboardKey A name.
	keyboard computerKeyDown: KeyboardKey D name.
	self assert: keyboard heldNotes asArray equals: #( 60 64 ).
	keyboard computerKeyUp: KeyboardKey D name.
	self assert: keyboard heldNotes asArray equals: #( 60 )
]

{ #category : 'tests' }
ICPianoTests >> testMousePressesTheKeyUnderItAndCallsBack [

	| rect |
	rect := keyboard keyRectOf: 48.
	keyboard pressAt: rect center x @ (rect bottom - 4).
	self assert: (keyboard isHeld: 48).
	self assert: downs first key equals: 48.
	self assert: downs first value > 100.
	keyboard pressAt: (keyboard keyRectOf: 50) center x @ (rect bottom - 4).
	self assert: ups asArray equals: #( 48 ).
	keyboard releasePointer.
	self assert: ups asArray equals: #( 48 50 ).
	self assert: keyboard heldNotes isEmpty
]

{ #category : 'tests' }
ICPianoTests >> testPreferredExtentFitsAllKeysBeforeLayout [
	"extent stays 0@0 until a layout pass: a window opened at it would be tiny"

	| last |
	last := keyboard keyRectOf: keyboard highestNote.
	self assert: keyboard preferredExtent equals: last right + keyboard caseMargin @ (last bottom + keyboard caseMargin).
	self assert: keyboard preferredExtent x > 1000
]

{ #category : 'tests' }
ICPianoTests >> testQRIPlayNothing [

	{ KeyboardKey Q. KeyboardKey R. KeyboardKey I } do: [ :each | keyboard computerKeyDown: each name ].
	self assert: downs isEmpty
]

{ #category : 'tests' }
ICPianoTests >> testWhiteKeysPlayNaturalNotes [

	self assert: keyboard pianoKeys size equals: 43.
	self assert: (keyboard pianoKeys noneSatisfy: [ :each | keyboard isBlackKey: each ])
]

{ #category : 'tests' }
ICPianoTests >> testZXChangeOctaveWithinLiveRange [

	keyboard computerKeyDown: KeyboardKey X name.
	keyboard computerKeyDown: KeyboardKey A name.
	self assert: downs last key equals: 72.
	self assert: keyboard computerOctaveName equals: 'C4'.
	10 timesRepeat: [ keyboard computerKeyDown: KeyboardKey Z name ].
	self assert: keyboard computerBaseNote equals: 0.
	self assert: keyboard computerOctaveName equals: 'C-2'.
	20 timesRepeat: [ keyboard computerKeyDown: KeyboardKey X name ].
	self assert: keyboard computerBaseNote equals: 120
]
