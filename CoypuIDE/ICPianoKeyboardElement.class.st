"
I am a PianoKeyboard that can be used with Coypu and Phausto.

I paint myself (keys, case, octave display) directly on the Alexandrie canvas: no child element per key. The look follows a vintage synth keybed: ivory white keys with a front lip, ebony black keys with a lit top and a shadow, a red felt strip, and an orange bar over the keys the computer keyboard plays.

The mouse plays the key under it; the lower you click, the louder the note (velocity 30 to 127). Dragging glides from key to key.

The computer keyboard plays as in Ableton Live (MIDI 60 is called C3):
- A S D F G H J K L ; ' are the white keys, from C: A is C, K the C one octave higher.
- W E   T Y U   O P are the black keys. Q, R and I play nothing: there is no black key between E and F, nor between B and C.
- Z moves one octave down, X one octave up.
- C lowers the velocity, V raises it.
The display on the left shows the octave of the computer keyboard and its velocity.

`callbackDown:` receives the note (and the velocity, if the block takes two arguments), `callbackUp:` the note.

```
(ICPianoKeyboardElement new
	callbackDown: [ :note :velocity | note traceCr ];
	callbackUp: [ :note | ];
	yourself)
```
To play a DSP, use `ICPianoKeyboardElement newForDsp: aDsp`.
"
Class {
	#name : 'ICPianoKeyboardElement',
	#superclass : 'BlElement',
	#instVars : [
		'whiteKeyWidth',
		'blackKeyWidth',
		'keyHeight',
		'lowestNote',
		'highestNote',
		'pianoKeys',
		'blackKeys',
		'callbackUp',
		'callbackDown',
		'keyRects',
		'held',
		'pressOrder',
		'pointerNote',
		'computerBaseNote',
		'computerVelocity',
		'heldComputerKeys'
	],
	#category : 'CoypuIDE-PianoKeyboard',
	#package : 'CoypuIDE',
	#tag : 'PianoKeyboard'
}

{ #category : 'case' }
ICPianoKeyboardElement class >> caseBackgroundForHeight: aHeight [
	"my glossy cabinet as a Bloc paint, for the panels around me (the knobs of a DSP UI)"

	^ BlLinearGradientPaint new
		  stops: (self caseStopsForHeight: aHeight);
		  start: 0 @ 0;
		  end: 0 @ aHeight;
		  yourself
]

{ #category : 'case' }
ICPianoKeyboardElement class >> caseHighlight [
	"the light catching the top edge of the cabinet"

	^ Color white alpha: 0.12
]

{ #category : 'case' }
ICPianoKeyboardElement class >> caseStopsForHeight: aHeight [
	"the gloss of the cabinet: a lit band 10 pixels deep at the top, fading to near black at the bottom"

	^ {
		  (0 -> (Color fromHexString: '3a3a40')).
		  ((10 / (aHeight max: 20)) -> (Color fromHexString: '27272c')).
		  (1 -> (Color fromHexString: '111113')) }
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement class >> computerKeyLabels [
	"the letters printed on the keys, in the order of computerKeys"

	^ #( 'A' 'W' 'S' 'E' 'D' 'F' 'T' 'G' 'Y' 'H' 'U' 'J' 'K' 'O' 'L' 'P' ';' '''' )
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement class >> computerKeyOffsets [
	"key name -> semitones above the C of the computer keyboard (Ableton Live layout)"

	| offsets |
	offsets := Dictionary new.
	self computerKeys doWithIndex: [ :each :index | offsets at: each name put: index - 1 ].
	^ offsets
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement class >> computerKeys [
	"from C: the home row plays the white keys, the row above the black keys"

	^ {
		  KeyboardKey A.
		  KeyboardKey W.
		  KeyboardKey S.
		  KeyboardKey E.
		  KeyboardKey D.
		  KeyboardKey F.
		  KeyboardKey T.
		  KeyboardKey G.
		  KeyboardKey Y.
		  KeyboardKey H.
		  KeyboardKey U.
		  KeyboardKey J.
		  KeyboardKey K.
		  KeyboardKey O.
		  KeyboardKey L.
		  KeyboardKey P.
		  KeyboardKey semicolon.
		  KeyboardKey quote }
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement class >> defaultComputerBaseNote [
	"C3 in Ableton's naming"

	^ 60
]

{ #category : 'instance creation' }
ICPianoKeyboardElement class >> newForDsp: aDsp [
	"the keyboard can play a DSP designed for MIDI control following Phausto/Faust rules"

	| anICPianoKeyboardElement |
	aDsp requirePianoKeyboard
		ifFalse: [ Error new signal: 'This is not a MIDI DSP check its creation' ]
		ifTrue: [
			anICPianoKeyboardElement := self new.
			anICPianoKeyboardElement initializeComputerKeysEventsTo: aDsp ].
	^ anICPianoKeyboardElement
]

{ #category : 'examples' }
ICPianoKeyboardElement class >> openPiano [

	<script>
	| space aPiano |
	aPiano := self new.
	aPiano
		callbackDown: [ :note :velocity | (note printString , ' down, velocity ' , velocity printString) traceCr ];
		callbackUp: [ :note | (note printString , ' up') traceCr ].
	space := BlSpace new
		         extent: aPiano preferredExtent;
		         title: 'ICPianoKeyboard'.
	space root background: Color black.
	space root addChild: aPiano.
	space show.
	aPiano requestFocus.
	^ space
]

{ #category : 'drawing' }
ICPianoKeyboardElement >> aeDrawGeometryOn: aeCanvas [

	super aeDrawGeometryOn: aeCanvas.
	self paintCaseOn: aeCanvas.
	self paintDisplayOn: aeCanvas.
	self paintKeysOn: aeCanvas
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> blackKeyHeight [

	^ (self keyHeight * 0.62) rounded
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> blackKeyWidth [

	^ blackKeyWidth ifNil: [ self whiteKeyWidth * 0.58 ]
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> blackKeyWidth: aNumber [

	blackKeyWidth := aNumber.
	self buildKeys
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> blackKeys [

	^ blackKeys
]

{ #category : 'private' }
ICPianoKeyboardElement >> blackOffsetOf: aNote [
	"offset of a black key from the boundary of its white keys, in white key widths: like a real keyboard, C# and F# lean left, D# and A# right"

	^ #( 0 -0.1 0 0.1 0 0 -0.12 0 0 0 0.12 0 ) at: aNote \\ 12 + 1
]

{ #category : 'private' }
ICPianoKeyboardElement >> buildKeys [
	"note -> rectangle in my coordinates, and my extent"

	| whiteIndex origin |
	pianoKeys := OrderedCollection new.
	blackKeys := OrderedCollection new.
	keyRects := OrderedDictionary new.
	origin := self keysOrigin.
	whiteIndex := 0.
	self lowestNote to: self highestNote do: [ :note |
		(self isBlackKey: note)
			ifTrue: [
				| centre |
				blackKeys add: note.
				centre := whiteIndex + (self blackOffsetOf: note) * self whiteKeyWidth.
				keyRects at: note put: (origin + (centre - (self blackKeyWidth / 2) @ 0) extent: self blackKeyWidth @ self blackKeyHeight) ]
			ifFalse: [
				pianoKeys add: note.
				keyRects at: note put: (origin + (whiteIndex * self whiteKeyWidth @ 0) extent: self whiteKeyWidth @ self keyHeight).
				whiteIndex := whiteIndex + 1 ] ].
	self extent: self preferredExtent.
	self invalidate
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> callbackDown [

	^ callbackDown
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> callbackDown: aBlock [
	"aBlock receives the note, and the velocity if it takes two arguments"

	callbackDown := aBlock
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> callbackUp [

	^ callbackUp
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> callbackUp: aBlock [

	callbackUp := aBlock
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> caseMargin [
	"the edge of the case around the keys. Not margin: that is BlElement's, read by the layouts"

	^ 10
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> color: aHexString [

	^ Color fromHexString: aHexString
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> computerBaseNote [
	"the note the A key plays"

	^ computerBaseNote
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> computerKeyDown: aKeyName [
	"Z and X change octave, C and V velocity; the playing keys play once, however long they repeat"

	| offset note |
	aKeyName = KeyboardKey Z name ifTrue: [ ^ self shiftComputerOctaveBy: -1 ].
	aKeyName = KeyboardKey X name ifTrue: [ ^ self shiftComputerOctaveBy: 1 ].
	aKeyName = KeyboardKey C name ifTrue: [ ^ self shiftComputerVelocityBy: -20 ].
	aKeyName = KeyboardKey V name ifTrue: [ ^ self shiftComputerVelocityBy: 20 ].
	offset := self class computerKeyOffsets at: aKeyName ifAbsent: [ ^ self ].
	(heldComputerKeys includesKey: aKeyName) ifTrue: [ ^ self ].
	note := computerBaseNote + offset.
	heldComputerKeys at: aKeyName put: note.
	self pressNote: note velocity: computerVelocity source: #computer
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> computerKeyUp: aKeyName [

	heldComputerKeys at: aKeyName ifPresent: [ :note |
		heldComputerKeys removeKey: aKeyName.
		self releaseNote: note source: #computer ]
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> computerOctaveName [
	"Ableton names MIDI 60 C3"

	^ 'C' , (computerBaseNote // 12 - 2) printString
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> computerVelocity [

	^ computerVelocity
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> fill: aRectangle top: aTopRadius bottom: aBottomRadius color: aColor on: aeCanvas [

	self fill: aRectangle top: aTopRadius bottom: aBottomRadius source: [ aeCanvas setSourceColor: aColor ] on: aeCanvas
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> fill: aRectangle top: aTopRadius bottom: aBottomRadius linear: aCollectionOfStops from: aPoint to: anotherPoint on: aeCanvas [
	"gradient stops are associations offset -> colour"

	self
		fill: aRectangle
		top: aTopRadius
		bottom: aBottomRadius
		source: [ aeCanvas setSourceLinearPatternStops: aCollectionOfStops start: aPoint end: anotherPoint ]
		on: aeCanvas
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> fill: aRectangle top: aTopRadius bottom: aBottomRadius source: aSourceBlock on: aeCanvas [

	aeCanvas
		pathFactory: [ :cairo |
			cairo
				roundedRectangleLeft: aRectangle left
				top: aRectangle top
				right: aRectangle right
				bottom: aRectangle bottom
				tl: aTopRadius
				tr: aTopRadius
				br: aBottomRadius
				bl: aBottomRadius ];
		setBackgroundWith: aSourceBlock;
		setBorderOff;
		drawFigure
]

{ #category : 'accessing - position' }
ICPianoKeyboardElement >> getNoteAtPosition: aPoint [
	"the note under aPoint, in my coordinates, or nil"

	^ (self noteAt: aPoint) ifNotNil: [ :hit | hit key ]
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> handlesComputerKey: aKeyName [
	"the playing keys and Z X C V"

	^ (self class computerKeyOffsets includesKey: aKeyName) or: [
		  { KeyboardKey Z. KeyboardKey X. KeyboardKey C. KeyboardKey V } anySatisfy: [ :each | each name = aKeyName ] ]
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> heldComputerKeys [

	^ heldComputerKeys
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> heldNotes [
	"the notes held by any source, the last pressed last"

	^ pressOrder copy
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> highestNote [

	^ highestNote
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> highestNote: aNote [

	highestNote := aNote.
	self buildKeys
]

{ #category : 'initialization' }
ICPianoKeyboardElement >> initialize [

	super initialize.
	lowestNote := 24.
	highestNote := 96.
	whiteKeyWidth := 24.
	keyHeight := 130.
	held := Dictionary new.
	pressOrder := OrderedCollection new.
	heldComputerKeys := Dictionary new.
	computerBaseNote := self class defaultComputerBaseNote.
	computerVelocity := 100.
	self background: Color transparent.
	self buildKeys.
	self initializeMouseEvents.
	self initializeComputerKeyboardEvents
]

{ #category : 'initialization' }
ICPianoKeyboardElement >> initializeComputerKeyboardEvents [

	"shortcuts such as Cmd+Z are not notes"
	self addEventHandlerOn: BlKeyDownEvent do: [ :event |
		(event modifiers isPrimaryModifier not and: [ self handlesComputerKey: event key name ]) ifTrue: [
			event consumed: true.
			self computerKeyDown: event key name ] ].
	self addEventHandlerOn: BlKeyUpEvent do: [ :event |
		(self handlesComputerKey: event key name) ifTrue: [
			event consumed: true.
			self computerKeyUp: event key name ] ].
	"a key let go in another window would never come up here"
	self addEventHandlerOn: BlBlurEvent do: [ :event | self releaseComputerKeys ].
	self addEventHandlerOn: BlElementAddedToSceneGraphEvent do: [ :event | self requestFocus ]
]

{ #category : 'initialization' }
ICPianoKeyboardElement >> initializeComputerKeysEventsTo: aDsp [
	"play aDsp, monophonic: the last key held sounds, and letting it go falls back to the one held before"

	self callbackDown: [ :note |
		aDsp setValue: note midiNoteToFreq parameter: 'freq'.
		aDsp setValue: 1 parameter: 'gate' ].
	self callbackUp: [ :note |
		pressOrder
			ifEmpty: [ aDsp setValue: 0 parameter: 'gate' ]
			ifNotEmpty: [ aDsp setValue: pressOrder last midiNoteToFreq parameter: 'freq' ] ].
	self requestFocus
]

{ #category : 'initialization' }
ICPianoKeyboardElement >> initializeMouseEvents [

	self addEventHandlerOn: BlMouseDownEvent do: [ :event |
		event consumed: true.
		self requestFocus.
		self pressAt: (self globalPointToLocal: event position) ].
	self addEventHandlerOn: BlDragStartEvent do: [ :event | event consumed: true ].
	self addEventHandlerOn: BlDragEvent do: [ :event | self pressAt: (self globalPointToLocal: event position) ].
	self addEventHandlerOn: BlDragEndEvent do: [ :event | self releasePointer ].
	self addEventHandlerOn: BlMouseUpEvent do: [ :event | self releasePointer ]
]

{ #category : 'testing' }
ICPianoKeyboardElement >> isBlackKey: midiNote [

	^ #( 1 3 6 8 10 ) includes: midiNote \\ 12
]

{ #category : 'testing' }
ICPianoKeyboardElement >> isHeld: aNote [

	^ (held at: aNote ifAbsent: [ #(  ) ]) notEmpty
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> keyHeight [

	^ keyHeight
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> keyHeight: aNumber [

	keyHeight := aNumber.
	self buildKeys
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> keyRectOf: aNote [

	^ keyRects at: aNote
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> keysOrigin [
	"the top left corner of the lowest key: the display is on the left, the felt and the range bar above"

	^ 112 @ 22
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> labelOfNote: aNote [
	"the computer key that plays aNote, or nil"

	| offset |
	offset := aNote - computerBaseNote.
	(offset between: 0 and: self class computerKeyLabels size - 1) ifFalse: [ ^ nil ].
	^ self class computerKeyLabels at: offset + 1
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> lowestNote [

	^ lowestNote
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> lowestNote: aNote [

	lowestNote := aNote.
	self buildKeys
]

{ #category : 'instance creation' }
ICPianoKeyboardElement >> newForDsp: aDsp [

	^ self class newForDsp: aDsp
]

{ #category : 'accessing - position' }
ICPianoKeyboardElement >> noteAt: aLocalPoint [
	"note -> velocity under aLocalPoint, or nil: the black keys first, as they lie on the white ones; the lower, the louder"

	| top velocity |
	top := self keysOrigin y.
	velocity := [ :height | (30 + (97 * ((aLocalPoint y - top / height max: 0) min: 1))) rounded ].
	(aLocalPoint y between: top and: top + self keyHeight) ifFalse: [ ^ nil ].
	keyRects keysAndValuesDo: [ :note :rect |
		((self isBlackKey: note) and: [ rect containsPoint: aLocalPoint ]) ifTrue: [ ^ note -> (velocity value: self blackKeyHeight) ] ].
	keyRects keysAndValuesDo: [ :note :rect |
		((self isBlackKey: note) not and: [ rect containsPoint: aLocalPoint ]) ifTrue: [ ^ note -> (velocity value: self keyHeight) ] ].
	^ nil
]

{ #category : 'painting' }
ICPianoKeyboardElement >> paintBlack: aNote on: aeCanvas [

	| rect isDown band label |
	rect := keyRects at: aNote.
	isDown := self isHeld: aNote.
	self paintShadowUnder: rect offset: (isDown ifTrue: [ 1 ] ifFalse: [ 3 ]) layers: (isDown ifTrue: [ 1 ] ifFalse: [ 3 ]) on: aeCanvas.
	self
		fill: rect
		top: 0
		bottom: 3
		linear: (isDown
				 ifTrue: [
					 {
						 (0 -> (self color: '080707')).
						 (0.18 -> (self color: '1c1a18')).
						 (0.8 -> (self color: '151312')).
						 (1 -> (self color: '040404')) } ]
				 ifFalse: [
					 {
						 (0 -> (self color: '0a0909')).
						 (0.18 -> (self color: '2a2724')).
						 (0.8 -> (self color: '1b1917')).
						 (1 -> (self color: '050505')) } ])
		from: rect topLeft
		to: rect topRight
		on: aeCanvas.
	"the front edge of the key: tall when up, thin when pressed"
	band := isDown ifTrue: [ 3 ] ifFalse: [ 8 ].
	self fill: (rect left @ (rect bottom - band) corner: rect bottomRight) top: 0 bottom: 3 color: (self color: '2f2b28') on: aeCanvas.
	self fill: (rect left @ (rect bottom - band - 1) extent: rect width @ 1) top: 0 bottom: 0 color: (self color: '0c0b0a') on: aeCanvas.
	isDown ifTrue: [
		self
			fill: (rect insetBy: 2 @ 0)
			top: 0
			bottom: 2
			linear: {
					(0 -> (self playColor alpha: 0.05)).
					(1 -> (self playColor alpha: 0.55)) }
			from: rect topLeft
			to: rect bottomLeft
			on: aeCanvas ].
	label := self labelOfNote: aNote.
	label ifNotNil: [
		self
			paintText: label
			centeredAt: rect center x
			baseline: rect bottom - band - 6
			size: 9
			color: (isDown ifTrue: [ Color white ] ifFalse: [ Color white alpha: 0.55 ])
			on: aeCanvas ]
]

{ #category : 'painting' }
ICPianoKeyboardElement >> paintCaseOn: aeCanvas [
	"the cabinet, the hole of the keybed, the red felt, and the orange bar over the keys the computer keyboard plays"

	| bounds bed first last range |
	bounds := 0 @ 0 extent: self extent.
	self
		fill: bounds
		top: 8
		bottom: 8
		linear: (self class caseStopsForHeight: bounds height)
		from: bounds topLeft
		to: bounds bottomLeft
		on: aeCanvas.
	self fill: (bounds left + 8 @ 0 extent: bounds width - 16 @ 1) top: 0 bottom: 0 color: self class caseHighlight on: aeCanvas.
	first := keyRects at: self lowestNote.
	last := keyRects at: self highestNote.
	bed := first left - 3 @ (first top - 6) corner: last right + 3 @ (first bottom + 3).
	self fill: bed top: 3 bottom: 4 color: (self color: '060606') on: aeCanvas.
	"the felt"
	self
		fill: (first left - 1 @ (first top - 4) corner: last right + 1 @ first top)
		top: 0
		bottom: 0
		linear: {
				(0 -> (self color: '5c0d10')).
				(1 -> (self color: '9b1b1f')) }
		from: 0 @ (first top - 4)
		to: 0 @ first top
		on: aeCanvas.
	range := self rangeOfComputerKeys.
	range ifNotNil: [
		self fill: (range left @ 8 corner: range right @ 11) top: 1.5 bottom: 1.5 color: self playColor on: aeCanvas.
		self fill: (range left @ 7 corner: range right @ 12) top: 2 bottom: 2 color: (self playColor alpha: 0.25) on: aeCanvas ]
]

{ #category : 'painting' }
ICPianoKeyboardElement >> paintDisplayOn: aeCanvas [
	"a small LCD with the octave and the velocity of the computer keyboard"

	| lcd lit dim |
	lcd := 12 @ (self keysOrigin y + 4) extent: 86 @ 70.
	self fill: (lcd translateBy: 0 @ 1) top: 4 bottom: 4 color: (Color white alpha: 0.08) on: aeCanvas.
	self fill: lcd top: 4 bottom: 4 color: (self color: '0b1410') on: aeCanvas.
	self
		fill: lcd
		top: 4
		bottom: 4
		linear: {
				(0 -> (Color black alpha: 0.6)).
				(0.12 -> (Color black alpha: 0)) }
		from: lcd topLeft
		to: lcd bottomLeft
		on: aeCanvas.
	lit := self color: '7dffb0'.
	dim := lit alpha: 0.45.
	self paintText: 'OCTAVE' at: lcd left + 8 @ (lcd top + 15) size: 9 color: dim on: aeCanvas.
	self paintText: self computerOctaveName at: lcd left + 8 @ (lcd top + 42) size: 26 color: lit on: aeCanvas.
	self paintText: 'VEL ' , computerVelocity printString at: lcd left + 8 @ (lcd top + 62) size: 10 color: dim on: aeCanvas.
	self paintText: 'Z' at: 14 @ (lcd bottom + 20) size: 11 color: (Color white alpha: 0.7) on: aeCanvas.
	self paintText: 'oct' at: 26 @ (lcd bottom + 20) size: 9 color: (Color white alpha: 0.4) on: aeCanvas.
	self paintText: 'X' at: 86 @ (lcd bottom + 20) size: 11 color: (Color white alpha: 0.7) on: aeCanvas.
	self paintText: 'C' at: 14 @ (lcd bottom + 36) size: 11 color: (Color white alpha: 0.7) on: aeCanvas.
	self paintText: 'vel' at: 26 @ (lcd bottom + 36) size: 9 color: (Color white alpha: 0.4) on: aeCanvas.
	self paintText: 'V' at: 86 @ (lcd bottom + 36) size: 11 color: (Color white alpha: 0.7) on: aeCanvas
]

{ #category : 'painting' }
ICPianoKeyboardElement >> paintKeysOn: aeCanvas [

	pianoKeys do: [ :each | self paintWhite: each on: aeCanvas ].
	blackKeys do: [ :each | self paintBlack: each on: aeCanvas ]
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> paintShadowUnder: aRectangle offset: anOffset layers: aNumberOfLayers on: aeCanvas [
	"a soft drop shadow: a few widening translucent layers"

	1 to: aNumberOfLayers do: [ :i |
		self
			fill: ((aRectangle translateBy: 0 @ anOffset) expandBy: i - 1)
			top: i
			bottom: 3 + i
			color: (Color black alpha: 0.55 / aNumberOfLayers)
			on: aeCanvas ]
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> paintText: aString at: aBaselinePoint size: aSize color: aColor on: aeCanvas [

	| font |
	aString isEmpty ifTrue: [ ^ self ].
	font := aeCanvas scaledFontForFace: AeFontManager globalInstance defaultFace size: aSize.
	aeCanvas restoreContextAfter: [
		aeCanvas
			setSourceColor: aColor;
			pathTranslate: aBaselinePoint.
		aeCanvas drawGlyphs: (font glyphArrayForString: aString) font: font ]
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> paintText: aString centeredAt: aCenterX baseline: aBaseline size: aSize color: aColor on: aeCanvas [

	| width |
	width := (aeCanvas scaledFontForFace: AeFontManager globalInstance defaultFace size: aSize) textExtentsOf: aString.
	self
		paintText: aString
		at: aCenterX - (width advanceX / 2) @ aBaseline
		size: aSize
		color: aColor
		on: aeCanvas
]

{ #category : 'painting' }
ICPianoKeyboardElement >> paintWhite: aNote on: aeCanvas [

	| rect isDown inner label |
	rect := keyRects at: aNote.
	isDown := self isHeld: aNote.
	self fill: rect top: 0 bottom: 4 color: (self color: '8d887d') on: aeCanvas.
	inner := rect left + 1 @ rect top corner: rect right - 1 @ (rect bottom - 1).
	self
		fill: inner
		top: 0
		bottom: 3
		linear: (isDown
				 ifTrue: [
					 {
						 (0 -> (self color: 'c9c3b5')).
						 (0.15 -> (self color: 'e5e0d4')).
						 (1 -> (self color: 'ebe7dd')) } ]
				 ifFalse: [
					 {
						 (0 -> (self color: 'd8d3c6')).
						 (0.12 -> (self color: 'f2eee4')).
						 (0.88 -> (self color: 'f7f4ec')).
						 (1 -> (self color: 'dcd7cb')) } ])
		from: rect topLeft
		to: rect bottomLeft
		on: aeCanvas.
	"the front lip: tall when up, thin when pressed"
	self
		fill: (rect left + 1 @ (rect bottom - (isDown ifTrue: [ 3 ] ifFalse: [ 6 ])) corner: rect right - 1 @ (rect bottom - 1))
		top: 0
		bottom: 3
		color: (self color: (isDown ifTrue: [ 'c2bcad' ] ifFalse: [ 'cfc9ba' ]))
		on: aeCanvas.
	isDown ifTrue: [
		self fill: (rect left + 1 @ rect top extent: 3 @ (rect height - 4)) top: 0 bottom: 0 color: (Color black alpha: 0.08) on: aeCanvas.
		self
			fill: inner
			top: 0
			bottom: 3
			linear: {
					(0 -> (self playColor alpha: 0)).
					(1 -> (self playColor alpha: 0.45)) }
			from: rect topLeft
			to: rect bottomLeft
			on: aeCanvas ].
	label := self labelOfNote: aNote.
	label ifNotNil: [
		self
			paintText: label
			centeredAt: rect center x
			baseline: rect bottom - 26
			size: 10
			color: (isDown ifTrue: [ self color: '5a3200' ] ifFalse: [ Color black alpha: 0.45 ])
			on: aeCanvas ].
	aNote \\ 12 = 0 ifTrue: [
		self
			paintText: 'C' , (aNote // 12 - 2) printString
			centeredAt: rect center x
			baseline: rect bottom - 11
			size: 8
			color: (Color black alpha: 0.4)
			on: aeCanvas ]
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> pianoKeys [
	"the white keys"

	^ pianoKeys
]

{ #category : 'private - painting' }
ICPianoKeyboardElement >> playColor [
	"Ableton's orange"

	^ self color: 'ff9a1f'
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> preferredExtent [
	"the size I need for all my keys: unlike extent, known before any layout pass"

	^ self keysOrigin x + (pianoKeys size * self whiteKeyWidth) + self caseMargin
	  @ (self keysOrigin y + self keyHeight + self caseMargin)
]

{ #category : 'event handling' }
ICPianoKeyboardElement >> pressAt: aLocalPoint [
	"the mouse plays the note under it; gliding to another key moves the note"

	| hit |
	hit := self noteAt: aLocalPoint.
	pointerNote = (hit ifNotNil: [ hit key ]) ifTrue: [ ^ self ].
	self releasePointer.
	hit ifNil: [ ^ self ].
	pointerNote := hit key.
	self pressNote: hit key velocity: hit value source: #pointer
]

{ #category : 'operations' }
ICPianoKeyboardElement >> pressNote: aNote velocity: aVelocity source: aSource [
	"play aNote for aSource (#pointer, #computer, or anything else such as a sequencer)"

	(aNote between: 0 and: 127) ifFalse: [ ^ self ].
	self setNote: aNote held: true source: aSource.
	callbackDown ifNotNil: [ callbackDown cull: aNote cull: aVelocity ]
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> rangeOfComputerKeys [
	"the horizontal span of the keys the computer keyboard plays, or nil when none is visible"

	| notes |
	notes := (computerBaseNote to: computerBaseNote + self class computerKeyLabels size - 1) select: [ :each | keyRects includesKey: each ].
	notes ifEmpty: [ ^ nil ].
	^ (keyRects at: notes first) left @ 0 corner: (keyRects at: notes last) right @ 0
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> releaseComputerKeys [

	heldComputerKeys copy keysDo: [ :each | self computerKeyUp: each ]
]

{ #category : 'operations' }
ICPianoKeyboardElement >> releaseNote: aNote source: aSource [

	(aNote between: 0 and: 127) ifFalse: [ ^ self ].
	self setNote: aNote held: false source: aSource.
	callbackUp ifNotNil: [ callbackUp cull: aNote ]
]

{ #category : 'event handling' }
ICPianoKeyboardElement >> releasePointer [

	pointerNote ifNil: [ ^ self ].
	self releaseNote: pointerNote source: #pointer.
	pointerNote := nil
]

{ #category : 'operations' }
ICPianoKeyboardElement >> setNote: aNote held: aBoolean source: aSource [
	"show aNote held or not without playing it, e.g. for notes that come from elsewhere"

	| sources |
	sources := held at: aNote ifAbsentPut: [ Set new ].
	aBoolean
		ifTrue: [ sources add: aSource ]
		ifFalse: [ sources remove: aSource ifAbsent: [  ] ].
	pressOrder remove: aNote ifAbsent: [  ].
	sources ifNotEmpty: [ pressOrder addLast: aNote ].
	self invalidate
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> shiftComputerOctaveBy: aNumber [
	"from C-2 to C8, as in Live; the keys still held keep sounding their note"

	computerBaseNote := (computerBaseNote + (12 * aNumber) max: 0) min: 120.
	self invalidate
]

{ #category : 'computer keyboard' }
ICPianoKeyboardElement >> shiftComputerVelocityBy: aNumber [

	computerVelocity := (computerVelocity + aNumber max: 1) min: 127.
	self invalidate
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> whiteKeyWidth [

	^ whiteKeyWidth
]

{ #category : 'accessing' }
ICPianoKeyboardElement >> whiteKeyWidth: aNumber [

	whiteKeyWidth := aNumber.
	self buildKeys
]
