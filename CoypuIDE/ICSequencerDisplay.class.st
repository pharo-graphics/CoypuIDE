"
I display a Coypu Sequencer as a row of step boxes, in the style of DiceTherapy (https://github.com/lucretiomsp/DiceTherapy): flat square cells on a black ground.

A step with a trig is filled with my triggeredColor and shows the note it plays; a step without a trig is black with a lavender border. Steps are grouped by beats of 4, and bars of 16 go on their own line. The sequencer key is shown at the top.

The NOTE / INDEX switch in the header chooses what the trigs show and what you type over them: the notes, or the sample indexes (extraParams at: #Index, sent as <key>Index). The trigs stay the same; indexes advance on trigs like notes, and in INDEX mode the trigs are lavender.

	(ICSequencerDisplay on: 16 rumba) openInWindow.
	(16 rumba notes: #(60 63 67); yourself) display triggeredColor: Color cyan.

"
Class {
	#name : 'ICSequencerDisplay',
	#superclass : 'BlElement',
	#instVars : [
		'sequencer',
		'triggeredColor',
		'stepSize',
		'editingIndex',
		'typedNote',
		'steps',
		'hoveredIndex',
		'shownGates',
		'shownNotes',
		'playheadIndex',
		'mode',
		'shownIndexes'
	],
	#category : 'CoypuIDE-stepSequencer',
	#package : 'CoypuIDE',
	#tag : 'stepSequencer'
}

{ #category : 'instance creation' }
ICSequencerDisplay class >> on: aSequencer [

	^ self new
		  sequencer: aSequencer;
		  yourself
]

{ #category : 'live refresh' }
ICSequencerDisplay >> checkForChanges [
	"redraw if my sequencer changed since I drew it, unless a note is being typed"

	sequencer ifNil: [ ^ self ].
	editingIndex ifNotNil: [ ^ self ].
	self isUpToDate ifFalse: [ self rebuild ]
]

{ #category : 'editing' }
ICSequencerDisplay >> commitNote [

	| index note |
	index := editingIndex.
	note := Number readFrom: typedNote ifFail: [ nil ].
	editingIndex := nil.
	typedNote := nil.
	note ifNotNil: [ self value: note atStep: index ].
	self rebuild
]

{ #category : 'playhead' }
ICSequencerDisplay >> dimStepAt: anIndex [
	"back to the step's own border, as drawn by newEmptyStep or newTriggeredStepWith:"

	(steps isNil or: [ anIndex > steps size ]) ifTrue: [ ^ self ].
	(steps at: anIndex)
		border: (BlBorder
				 paint: ((sequencer gates at: anIndex) > 0
						  ifTrue: [ self trigColor lighter ]
						  ifFalse: [ self ruleColor ])
				 width: 1);
		effect: BlNullEffect new;
		elevation: (BlRelativeElevation elevation: 0)
]

{ #category : 'accessing' }
ICSequencerDisplay >> editingIndex [

	^ editingIndex
]

{ #category : 'actions' }
ICSequencerDisplay >> gateAt: anIndex put: aValue [
	"change a copy, so a playing sequencer never sees half-changed gates"

	| newGates |
	newGates := sequencer gates copy.
	newGates at: anIndex put: aValue.
	sequencer gates: newGates
]

{ #category : 'playhead' }
ICSequencerDisplay >> glowColor [
	"DiceTherapy's print white"

	^ Color fromHexString: 'f7f2ff'
]

{ #category : 'playhead' }
ICSequencerDisplay >> glowStepAt: anIndex [

	(steps isNil or: [ anIndex > steps size ]) ifTrue: [ ^ self ].
	(steps at: anIndex)
		border: (BlBorder paint: self glowColor width: 1);
		effect: (BlGaussianShadowEffect color: self glowColor width: 14 offset: 0 @ 0);
		elevation: (BlRelativeElevation elevation: 1)
]

{ #category : 'colors' }
ICSequencerDisplay >> groundColor [

	^ Color black
]

{ #category : 'editing' }
ICSequencerDisplay >> hoverStepAt: anIndex [

	hoveredIndex := anIndex.
	self requestFocus
]

{ #category : 'colors' }
ICSequencerDisplay >> indexColor [
	"the trigs in INDEX mode, so the mode shows at a glance"

	^ self softColor
]

{ #category : 'accessing' }
ICSequencerDisplay >> indexes [
	"my sequencer's sample indexes, advancing on trigs like its notes"

	^ sequencer extraParams at: #Index ifAbsent: [ #(  ) ]
]

{ #category : 'actions' }
ICSequencerDisplay >> indexes: anArray [

	sequencer extraParams at: #Index put: anArray
]

{ #category : 'initialization' }
ICSequencerDisplay >> initialize [

	super initialize.
	triggeredColor := Color fromHexString: 'ff9933'.
	stepSize := 30.
	mode := #notes.
	self
		layout: (BlLinearLayout vertical cellSpacing: 4);
		padding: (BlInsets
				 top: 6
				 left: 9
				 bottom: 6
				 right: 9);
		background: self groundColor;
		constraintsDo: [ :c |
				c horizontal fitContent.
				c vertical fitContent ].
	self
		addEventHandlerOn: BlTextInputEvent do: [ :evt | self typeText: evt text asString ];
		addEventHandlerOn: BlKeyDownEvent do: [ :evt | self pressKey: evt key ]
]

{ #category : 'live refresh' }
ICSequencerDisplay >> isUpToDate [
	"do my steps still show my sequencer's gates, notes and indexes?"

	^ sequencer gates = shownGates and: [ sequencer notes = shownNotes and: [ self indexes = shownIndexes ] ]
]

{ #category : 'building' }
ICSequencerDisplay >> labelFor: aRopedText color: aColor [

	^ BlTextElement new
		  text: (aRopedText
				   foreground: aColor;
				   yourself);
		  yourself
]

{ #category : 'editing' }
ICSequencerDisplay >> leaveStepAt: anIndex [

	anIndex = editingIndex ifTrue: [ self commitNote ].
	anIndex = hoveredIndex ifTrue: [ hoveredIndex := nil ]
]

{ #category : 'accessing' }
ICSequencerDisplay >> mode [
	"#notes or #indexes: what my trigs show and what typing over them sets"

	^ mode
]

{ #category : 'accessing' }
ICSequencerDisplay >> mode: aSymbol [
	"a note being typed is dropped, as with escape"

	mode := aSymbol.
	self stopEditing
]

{ #category : 'colors' }
ICSequencerDisplay >> modeColor [
	"the fill of the active NOTE / INDEX button"

	^ self trigColor
]

{ #category : 'private' }
ICSequencerDisplay >> monospaceFontName [

	^ 'Source Code Pro'
]

{ #category : 'building' }
ICSequencerDisplay >> newBarWith: aCollectionOfSteps [

	^ BlElement new
		  clipChildren: false;
		  layout: (BlLinearLayout horizontal cellSpacing: 9);
		  constraintsDo: [ :c |
				  c horizontal fitContent.
				  c vertical fitContent ];
		  addChildren: ((self split: aCollectionOfSteps every: self stepsPerBeat) collect: [ :beatSteps | self newBeatWith: beatSteps ]);
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newBeatWith: aCollectionOfSteps [

	^ BlElement new
		  clipChildren: false;
		  layout: (BlLinearLayout horizontal cellSpacing: 3);
		  constraintsDo: [ :c |
				  c horizontal fitContent.
				  c vertical fitContent ];
		  addChildren: aCollectionOfSteps;
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newEmptyStep [

	^ self newStepFilledWith: self groundColor border: self ruleColor
]

{ #category : 'building' }
ICSequencerDisplay >> newGrid [
	"one line per bar, the steps of a bar grouped by beats. No clipping, so the playhead glow shows around its step"

	^ BlElement new
		  clipChildren: false;
		  layout: (BlLinearLayout vertical cellSpacing: 3);
		  constraintsDo: [ :c |
				  c horizontal fitContent.
				  c vertical fitContent ];
		  addChildren: ((self split: self newSteps every: self stepsPerBar) collect: [ :barSteps | self newBarWith: barSteps ]);
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newHeader [

	^ BlElement new
		  layout: (BlLinearLayout horizontal alignBottomLeft cellSpacing: 9);
		  constraintsDo: [ :c |
				  c horizontal fitContent.
				  c vertical fitContent ];
		  addChildren: {
				  (self
					   labelFor: (self title asRopedText
							    bold;
							    fontSize: 17;
							    yourself)
					   color: triggeredColor).
				  (self
					   labelFor: (self summary asRopedText
							    fontName: self monospaceFontName;
							    fontSize: 10;
							    yourself)
					   color: self softColor).
				  self newModeSwitch };
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newModeButton: aLabel for: aMode [
	"a flat cell, filled when aMode is my mode; a press switches to it"

	| isOn |
	isOn := mode = aMode.
	^ (self
		   labelFor: (aLabel asRopedText
				    bold;
				    fontName: self monospaceFontName;
				    fontSize: 10;
				    yourself)
		   color: (isOn
				    ifTrue: [ self groundColor ]
				    ifFalse: [ self softColor ]))
		  background: (isOn
				   ifTrue: [ self modeColor ]
				   ifFalse: [ self groundColor ]);
		  border: (BlBorder paint: self ruleColor width: 1);
		  padding: (BlInsets
				   top: 2
				   left: 5
				   bottom: 2
				   right: 5);
		  addEventHandlerOn: BlMouseDownEvent do: [ :evt |
				  evt primaryButtonPressed ifTrue: [
						  evt consumed: true.
						  self mode: aMode ] ];
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newModeSwitch [

	^ BlElement new
		  layout: (BlLinearLayout horizontal cellSpacing: 3);
		  constraintsDo: [ :c |
				  c horizontal fitContent.
				  c vertical fitContent ];
		  addChildren: {
				  (self newModeButton: 'NOTE' for: #notes).
				  (self newModeButton: 'INDEX' for: #indexes) };
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newNoteLabel: aString [
	"the label lets the mouse through to its step, so replacing it while typing never sends the step a mouse leave"

	^ (self
		   labelFor: (aString asRopedText
				    bold;
				    fontName: self monospaceFontName;
				    fontSize: self noteFontSize;
				    yourself)
		   color: self groundColor)
		  preventMouseEvents;
		  constraintsDo: [ :c |
				  c frame horizontal alignCenter.
				  c frame vertical alignCenter ];
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newRule [

	^ BlElement new
		  background: self ruleColor;
		  constraintsDo: [ :c |
				  c horizontal matchParent.
				  c vertical exact: 1 ];
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newStepFilledWith: aColor border: aBorderColor [

	^ BlElement new
		  extent: stepSize @ stepSize;
		  padding: (BlInsets all: 2);
		  background: aColor;
		  border: (BlBorder paint: aBorderColor width: 1);
		  layout: BlFrameLayout new;
		  yourself
]

{ #category : 'building' }
ICSequencerDisplay >> newSteps [
	"the notes (or indexes) advance only on trigs, as when the sequencer plays. Pressing a step switches it between rest and trig; typing over a step sets its note (or index).
	Steps react on mouse down, not on BlClickEvent: Bloc drops a click when down and up do not hit the same element (a lane rebuilt in between, a press before the new steps are laid out) and turns a quick second click into a double click"

	| trigCount |
	trigCount := 0.
	^ steps := (1 to: sequencer gates size) collect: [ :index |
			           | step |
			           step := (sequencer gates at: index) > 0
				                   ifTrue: [
						                   trigCount := trigCount + 1.
						                   self newTriggeredStepWith: (self valueForTrig: trigCount) ]
				                   ifFalse: [ self newEmptyStep ].
			           step
				           addEventHandlerOn: BlMouseDownEvent do: [ :evt | self pressStepAt: index with: evt ];
				           addEventHandlerOn: BlMouseEnterEvent do: [ :evt | self hoverStepAt: index ];
				           addEventHandlerOn: BlMouseLeaveEvent do: [ :evt | self leaveStepAt: index ];
				           yourself ]
]

{ #category : 'building' }
ICSequencerDisplay >> newTriggeredStepWith: aNoteOrNil [

	| step |
	step := self newStepFilledWith: self trigColor border: self trigColor lighter.
	aNoteOrNil ifNotNil: [ step addChild: (self newNoteLabel: (self noteStringFor: aNoteOrNil)) ].
	^ step
]

{ #category : 'actions' }
ICSequencerDisplay >> note: aNumber atStep: anIndex [

	self value: aNumber atStep: anIndex in: #notes
]

{ #category : 'accessing' }
ICSequencerDisplay >> noteFontSize [
	"fixed, so smaller steps keep readable notes"

	^ 12
]

{ #category : 'private' }
ICSequencerDisplay >> noteForTrig: anIndex [

	^ self value: anIndex forTrigIn: sequencer notes
]

{ #category : 'private' }
ICSequencerDisplay >> noteStringFor: aNote [

	aNote isNumber ifFalse: [ ^ aNote asString ].
	^ aNote isInteger
		  ifTrue: [ aNote printString ]
		  ifFalse: [ aNote printShowingDecimalPlaces: 1 ]
]

{ #category : 'opening' }
ICSequencerDisplay >> openInWindow [
	"open me in a window that follows my size, refreshes when my sequencer changes and shows the playhead"

	| space |
	space := BlSpace new.
	space title: 'Sequencer ' , self title.
	space root
		background: self groundColor;
		addChild: self.
	self addEventHandlerOn: BlElementExtentChangedEvent do: [ :evt | space extent: evt target extent ].
	self watchEvery: self refreshDelay.
	self watchPlayheadEvery: self playheadDelay.
	space show.
	^ space
]

{ #category : 'playhead' }
ICSequencerDisplay >> playheadDelay [

	^ 15 milliSeconds
]

{ #category : 'playhead' }
ICSequencerDisplay >> playheadIndex [

	^ playheadIndex
]

{ #category : 'playhead' }
ICSequencerDisplay >> playheadIndexIn: aPerformance [
	"the step sounding now, or nil when aPerformance is not playing my sequencer.
	Performer >> playFor: plays step (transportStep \\ size + 1), then increments transportStep"

	| process |
	process := aPerformance activeProcess.
	(process isNil or: [ process isTerminated ]) ifTrue: [ ^ nil ].
	(sequencer isNil or: [ sequencer gates isEmpty ]) ifTrue: [ ^ nil ].
	(aPerformance values anySatisfy: [ :each | each == sequencer ]) ifFalse: [ ^ nil ].
	^ aPerformance transportStep - 1 \\ sequencer gates size + 1
]

{ #category : 'editing' }
ICSequencerDisplay >> pressKey: aKey [

	editingIndex ifNil: [ ^ self ].
	aKey = KeyboardKey enter ifTrue: [ ^ self commitNote ].
	aKey = KeyboardKey escape ifTrue: [ ^ self stopEditing ].
	aKey = KeyboardKey backspace ifTrue: [
			typedNote := typedNote allButLast.
			self showTypedNote ]
]

{ #category : 'actions' }
ICSequencerDisplay >> pressStepAt: anIndex with: aMouseDownEvent [
	"only the primary button toggles, so a right click never changes the pattern"

	aMouseDownEvent primaryButtonPressed ifFalse: [ ^ self ].
	aMouseDownEvent consumed: true.
	self toggleStepAt: anIndex
]

{ #category : 'building' }
ICSequencerDisplay >> rebuild [

	self removeChildren.
	sequencer ifNil: [ ^ self ].
	shownGates := sequencer gates copy.
	shownNotes := sequencer notes copy.
	shownIndexes := self indexes copy.
	self addChildren: {
			self newHeader.
			self newRule.
			self newGrid }.
	playheadIndex ifNotNil: [ self glowStepAt: playheadIndex ]
]

{ #category : 'live refresh' }
ICSequencerDisplay >> refreshDelay [

	^ 200 milliSeconds
]

{ #category : 'colors' }
ICSequencerDisplay >> ruleColor [

	^ Color fromHexString: '9a78dc'
]

{ #category : 'accessing' }
ICSequencerDisplay >> sequencer [

	^ sequencer
]

{ #category : 'accessing' }
ICSequencerDisplay >> sequencer: aSequencer [

	sequencer := aSequencer.
	self rebuild
]

{ #category : 'playhead' }
ICSequencerDisplay >> showPlayheadAt: anIndexOrNil [
	"move the glow; only the two steps involved change, nothing is rebuilt"

	anIndexOrNil = playheadIndex ifTrue: [ ^ self ].
	playheadIndex ifNotNil: [ self dimStepAt: playheadIndex ].
	playheadIndex := anIndexOrNil.
	playheadIndex ifNotNil: [ self glowStepAt: playheadIndex ]
]

{ #category : 'editing' }
ICSequencerDisplay >> showTypedNote [
	"update only the step being typed in, so nothing is rebuilt under the mouse"

	(steps at: editingIndex)
		background: self trigColor;
		border: (BlBorder paint: Color white width: 2);
		removeChildren;
		addChild: (self newNoteLabel: typedNote , '_')
]

{ #category : 'colors' }
ICSequencerDisplay >> softColor [

	^ Color fromHexString: 'c2aef0'
]

{ #category : 'private' }
ICSequencerDisplay >> split: aCollection every: anInteger [

	^ (1 to: aCollection size by: anInteger) collect: [ :start |
		  aCollection copyFrom: start to: (start + anInteger - 1 min: aCollection size) ]
]

{ #category : 'accessing' }
ICSequencerDisplay >> stepSize [

	^ stepSize
]

{ #category : 'accessing' }
ICSequencerDisplay >> stepSize: aNumber [

	stepSize := aNumber.
	self rebuild
]

{ #category : 'accessing' }
ICSequencerDisplay >> steps [

	^ steps
]

{ #category : 'accessing' }
ICSequencerDisplay >> stepsPerBar [

	^ 16
]

{ #category : 'accessing' }
ICSequencerDisplay >> stepsPerBeat [

	^ 4
]

{ #category : 'editing' }
ICSequencerDisplay >> stopEditing [

	editingIndex := nil.
	typedNote := nil.
	self rebuild
]

{ #category : 'private' }
ICSequencerDisplay >> summary [

	^ sequencer gates size printString , ' steps · ' , sequencer numberOfTrigs printString , ' trigs'
]

{ #category : 'accessing' }
ICSequencerDisplay >> title [
	"the sequencer key as a plain string, so a Symbol shows without its hash"

	^ (sequencer seqKey ifNil: [ 'sequencer' ]) asString asUppercase
]

{ #category : 'actions' }
ICSequencerDisplay >> toggleStepAt: anIndex [
	"switch the step at anIndex between rest and trig in my sequencer, then redraw. The sequencer keeps its length"

	editingIndex := nil.
	typedNote := nil.
	self gateAt: anIndex put: ((sequencer gates at: anIndex) > 0
			 ifTrue: [ 0 ]
			 ifFalse: [ 1 ]).
	self rebuild
]

{ #category : 'colors' }
ICSequencerDisplay >> trigColor [

	^ mode = #indexes
		  ifTrue: [ self indexColor ]
		  ifFalse: [ triggeredColor ]
]

{ #category : 'private' }
ICSequencerDisplay >> trigNumberAt: anIndex [

	^ ((sequencer gates first: anIndex) select: [ :gate | gate > 0 ]) size
]

{ #category : 'accessing' }
ICSequencerDisplay >> triggeredColor [

	^ triggeredColor
]

{ #category : 'accessing' }
ICSequencerDisplay >> triggeredColor: aColor [

	triggeredColor := aColor.
	self rebuild
]

{ #category : 'editing' }
ICSequencerDisplay >> typeText: aString [

	| digits |
	hoveredIndex ifNil: [ ^ self ].
	"indexes are whole numbers"
	digits := aString select: [ :each | each isDigit or: [ each = $. and: [ mode = #notes ] ] ].
	digits ifEmpty: [ ^ self ].
	editingIndex = hoveredIndex ifFalse: [
			editingIndex ifNotNil: [ self commitNote ].
			editingIndex := hoveredIndex.
			typedNote := '' ].
	digits := typedNote , digits.
	typedNote := digits copyFrom: 1 to: (digits size min: 5).
	self showTypedNote
]

{ #category : 'playhead' }
ICSequencerDisplay >> updatePlayheadFrom: aPerformance [

	self showPlayheadAt: (self playheadIndexIn: aPerformance)
]

{ #category : 'actions' }
ICSequencerDisplay >> value: aNumber atStep: anIndex [
	"set the note, or the index in INDEX mode, of the step at anIndex"

	self value: aNumber atStep: anIndex in: mode
]

{ #category : 'actions' }
ICSequencerDisplay >> value: aNumber atStep: anIndex in: aMode [
	"set the note (aMode #notes) or sample index (#indexes) of the step at anIndex, making a rest a trig.
	The values are spread one per trig first, so every other trig keeps its own. Notes missing so far become aNumber, indexes 0"

	| values trigNumber |
	values := self valuesIn: aMode.
	values := ((1 to: (sequencer numberOfTrigs max: values size)) collect: [ :each | self value: each forTrigIn: values ])
		          asOrderedCollection.
	trigNumber := self trigNumberAt: anIndex.
	(sequencer gates at: anIndex) > 0
		ifTrue: [ values at: trigNumber put: aNumber ]
		ifFalse: [
				values add: aNumber beforeIndex: trigNumber + 1.
				self gateAt: anIndex put: 1 ].
	values := (values collect: [ :each |
			           each ifNil: [
					           aMode = #notes
						           ifTrue: [ aNumber ]
						           ifFalse: [ 0 ] ] ]) asArray.
	aMode = #notes
		ifTrue: [ sequencer notes: values ]
		ifFalse: [ self indexes: values ]
]

{ #category : 'private' }
ICSequencerDisplay >> value: aTrigNumber forTrigIn: aCollection [
	"the value played on that trig, wrapping as the sequencer does; nil when there are none"

	aCollection isEmptyOrNil ifTrue: [ ^ nil ].
	^ aCollection at: aTrigNumber - 1 \\ aCollection size + 1
]

{ #category : 'private' }
ICSequencerDisplay >> valueForTrig: aTrigNumber [
	"what the trig shows in my mode"

	^ self value: aTrigNumber forTrigIn: (self valuesIn: mode)
]

{ #category : 'private' }
ICSequencerDisplay >> valuesIn: aMode [

	^ aMode = #notes
		  ifTrue: [ sequencer notes ]
		  ifFalse: [ self indexes ]
]

{ #category : 'live refresh' }
ICSequencerDisplay >> watchEvery: aDuration [
	"poll for changes from the UI thread; the task ends with my window"

	self enqueueTask: (BlRepeatedTaskAction new
			 delay: aDuration;
			 action: [ self checkForChanges ];
			 yourself)
]

{ #category : 'playhead' }
ICSequencerDisplay >> watchPlayheadEvery: aDuration [
	"follow the performance's transport from the UI thread; the task ends with my window"

	self enqueueTask: (BlRepeatedTaskAction new
			 delay: aDuration;
			 action: [ self updatePlayheadFrom: Performance uniqueInstance ];
			 yourself)
]
