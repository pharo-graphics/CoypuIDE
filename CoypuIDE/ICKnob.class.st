"
""
I am the base class for CoypuIDE circular knobs: a rotary control that adjusts a
continuous value by dragging, clicking or using the arrow keys.

Visually I am built from five parts, all centered on each other by a frame layout:
an outer ring (static background arc), the knob disk itself, a marker on the knob
showing the current angle, a colored arc that fills as the value grows, and three
labels (min, current, max) plus an optional name label above them.

!! Creating a knob

	ICKnob new.
	ICKnob label: 'Cutoff'.
	ICKnob label: 'Cutoff' minValue: 20 maxValue: 20000.
	ICKnob label: 'Cutoff' minValue: 20 maxValue: 20000 callBack: [ :v | synth cutoff: v ].
	ICKnob label: 'Cutoff' diameter: 120.

For a Phausto parameter, #fromDictionary:forDsp: and #openForParam:dsp: wire the
range and the callback up automatically.

!! Size

My size is driven entirely by #diameter. Every other dimension - my own extent, the
outer ring, the arc, the marker, the padding and the font size - is derived from it,
so a knob can be resized at any time without a scale transformation and without
blurring:

	knob diameter: 120.
	knob resetSize.

#diameter: re-applies the new size to every sub-element through #applySize. Setting
it before or after I am added to a space both work. Subclasses that want a different
natural size override #defaultDiameter rather than touching #initialize.

!! Value

	knob minValue: 0; maxValue: 127; stepValue: 1.   """"or simply: knob forMidi""""
	knob setValue: 64.
	knob setToMin.
	knob setToMax.
	knob callBack: [ :v | v inspect ].

The callback is called on every value change with the new value as its only argument.
It belongs to the user: I never install one myself, and the current-value label is
updated independently of it.

!! Subclassing

Override any of #backColor, #knobColor, #diskColor, #markerColor, #outerRingColor,
#textColor and #valueColor to restyle me; #defaultDiameter to resize me; and
#knobSize, #outerRingSize, #diskSize, #widgetSize or #fontSz to change my proportions.
Keep those last ones expressed as ratios of #diameter, otherwise resizing breaks.

!! Internal representation and key implementation points

My state is the angle, not the value: #angle: clamps to the range #minAngle.. #maxAngle
(-135 to 135 by default), then #doOperations rotates the marker, redraws the arc and
derives the value through #angleToValue. #valueToAngle is the inverse and is what
#setValue: uses. This is why the value can never leave its range whatever the input.

centerPosition holds my center in space coordinates and is what pointer events are
measured against. It can only be computed once I have been laid out, so #position:
and #applySize both re-arm a #whenLayoutedDoOnce: to refresh it. A resize that
forgets to do this leaves click-to-angle mapping silently wrong.
""
"
Class {
	#name : 'ICKnob',
	#superclass : 'ICSlider',
	#instVars : [
		'inputText',
		'inputLabel',
		'minValue',
		'maxValue',
		'currentValue',
		'callBack',
		'stepValue',
		'knob',
		'disk',
		'diameter',
		'angle',
		'minAngle',
		'maxAngle',
		'centerPosition',
		'minLabel',
		'maxLabel',
		'currentLabel',
		'outerRing',
		'marker'
	],
	#category : 'CoypuIDE-slider',
	#package : 'CoypuIDE',
	#tag : 'slider'
}

{ #category : 'examples' }
ICKnob class >> allKnobExamples [

	<script>
	| container e1 e2 e3 e4 e5 e6 e7 e8 |
	container := BlElement new
		             geometry: BlRectangleGeometry new;
		             layout: (BlGridLayout new
				              columnCount: 4;
				              cellSpacing: 0);
		             constraintsDo: [ :c |
				             c horizontal matchParent.
				             c vertical matchParent ];
		             background: Color black.


	e1 := ICKnob label: 'ICDarkKnob'.


	e2 := ICLightKnob label: 'ICLightKnob'.
	e3 := ICDarkKnob2 label: 'ICDarkKnob2'.
	e4 := ICDarkKnob3 label: 'ICDarkKnob3'.
	e5 := ICDarkKnob4 label: 'ICDarkKnob4'.
	e6 := ICDarkKnob5 label: 'ICDarkKnob5'.
	e7 := ICDialKnob label: 'ICDialKnob'.
	e8 := ICSimpleKnob label: 'ICSimpleKnob'.


	container addChildren: {
			e1.
			e2.
			e3.
			e4.
			e5.
			e6.
			e7.
			e8 }.
	container openInNewSpace
]

{ #category : 'examples' }
ICKnob class >> basicExample [

	<script>
	| knob |
	knob := self new position: 100 @ 100.

	knob openInSpace.

	"knob callBack: [ :v | v inspect ]"
]

{ #category : 'defaults' }
ICKnob class >> defaultDiameter [ 
	"Overridden by subclasses that want a different natural size."
^ 60
]

{ #category : 'examples' }
ICKnob class >> differentSizesExample [ 

	<script>
	| knobs container space |
	knobs := #( 48 96 144 ) collect: [ :d |
		         ((self label: d printString , ' px') diameter: d)
			         constraintsDo: [ :c | c margin: (BlInsets all: 12) ];
			         yourself ].

	container := BlElement new
		             layout: BlLinearLayout horizontal alignCenter;
		             constraintsDo: [ :c |
			             c horizontal matchParent.
			             c vertical matchParent ];
		             background: Color black;
		             addChildren: knobs;
		             yourself.

	space := BlSpace new.
	space extent: 860 @ 440.
	space title: 'ICKnob - three sizes'.
	space root
		background: Color black;
		addChild: container.
	space show

]

{ #category : 'instance creation' }
ICKnob class >> fromDictionary: aDictionary [
]

{ #category : 'instance creation' }
ICKnob class >> fromDictionary: aDictionary forDsp: aDsp [
( aDictionary at: #label ) traceCr.
	^ (self
		   label: (aDictionary at: #shortname)
		   minValue: (aDictionary at: #min)
		   maxValue: (aDictionary at: #max)
		   callBack: [ :i | aDsp setValue: i ofItem: aDictionary ])
		  setValue: (aDictionary at: #init); stepValue: (aDictionary at: #step)
]

{ #category : 'initialization' }
ICKnob class >> label: aString [
	|e|
	e:= self new inputText: aString.
	e initializeLabel.
	^ e.
	
]

{ #category : 'as yet unclassified' }
ICKnob class >> label: aString diameter: aNumber [ 

	^ (self label: aString) diameter: aNumber
]

{ #category : 'initialization' }
ICKnob class >> label: aString minValue: min maxValue: max [
	|e|
	e:= self new inputText: aString.
	e minValue: min.
	e maxValue: max.
	e setToMin.
	e initializeLabel.
	^ e.
	
]

{ #category : 'initialization' }
ICKnob class >> label: aString minValue: min maxValue: max callBack: aBlock [

	| e |
	e := self label: aString minValue: min maxValue: max.
	e callBack: aBlock.
	^ e
]

{ #category : 'initialization' }
ICKnob class >> openForAllParameters: aDsp [

	| container allParams allKnobs |
	allParams := aDsp allParameters.
	allKnobs := OrderedCollection new.
	allParams do: [ :k |
		allKnobs add: (self
				 label: k  minValue: (aDsp getParamMin: (aDsp getParamIndex: k)) maxValue: (aDsp getParamMax: (aDsp getParamIndex: k))
				 callBack: [ :i | aDsp setValue: i parameter: k ]) ].
	container := BlElement new
		             geometry: BlRectangleGeometry new;
		             layout: (BlGridLayout new
				              columnCount: 4;
				              cellSpacing: 0);
		             constraintsDo: [ :c |
			             c horizontal matchParent.
			             c vertical matchParent ];
		             background: Color darkGray.


	container addChildren: allKnobs.
	container openInNewSpace
]

{ #category : 'accessing' }
ICKnob >> angle [ 

	^ angle 
]

{ #category : 'accessing' }
ICKnob >> angle: aNumber [

	| tmp |
	tmp := aNumber.
	aNumber >= 180 ifTrue: [ tmp := aNumber - 360 ].
	angle := tmp.
	tmp < -135 ifTrue: [ angle := -135 ].
	tmp > 135 ifTrue: [ angle := 135 ].

	self doOperations.

]

{ #category : 'api - operations' }
ICKnob >> angleToValue [

	| normalized mapped |
	normalized := self angle - self minAngle
	              / (self maxAngle - self minAngle).
	mapped := normalized * (self maxValue - self minValue)
	          + self minValue.
	^ mapped asFloat
]

{ #category : 'size' }
ICKnob >> applyLabelSizes [
	| inset |
	inset := self diameter / 3.
	minLabel transformDo: [ :t | t translateBy: inset @ inset negated ].
	maxLabel transformDo: [ :t | t translateBy: inset negated @ inset negated ].
	currentLabel transformDo: [ :t | t translateBy: 0 @ (self diameter / 6) negated ].
	{ minLabel. maxLabel. currentLabel. inputLabel } do: [ :l |
		l ifNotNil: [ l text fontSize: self fontSz ] ]
]

{ #category : 'size' }
ICKnob >> applyMarkerSize [
	| w h |
	w := self diameter / 6.
	h := self diameter / 3.
	marker
		extent: w @ h;
		geometry: (BlRoundedRectangleGeometry cornerRadius: w / 2);
		position: ((self knobSize - w) / 2) @ (self diameter / 12)
]

{ #category : 'api - operations' }
ICKnob >> applySize [ 
	self extent: self widgetSize asPoint.
	self padding: (BlInsets all: self diameter / 8).
	knob extent: self knobSize asPoint.
	disk ifNotNil: [ :aDisk | aDisk extent: self diskSize asPoint ].
	outerRing ifNotNil: [ :aRing | aRing extent: self outerRingSize asPoint ].
	self applyMarkerSize.
	self applyLabelSizes.
	self whenLayoutedDoOnce: [
		self centerPosition: self positionInSpace + (self extent / 2) ]
]

{ #category : 'accessing' }
ICKnob >> backColor [
	^ (Color veryVeryDarkGray)
]

{ #category : 'accessing' }
ICKnob >> callBack [ 

	^ callBack 
]

{ #category : 'accessing' }
ICKnob >> callBack: aBlock [

	callBack := aBlock 
]

{ #category : 'accessing' }
ICKnob >> centerPosition [
	"my centre in space coordinates, where mouse events are, computed now: a value cached at first layout goes stale once a grid reflows (DSP>>buildUI drops columns) or a scroller moves me"

	^ self isAttachedToSceneGraph
		  ifTrue: [ self localPointToGlobal: self extent / 2 ]
		  ifFalse: [ centerPosition ]
]

{ #category : 'accessing' }
ICKnob >> centerPosition: aPosition [

	centerPosition := aPosition
]

{ #category : 'accessing' }
ICKnob >> clickAt: aPoint [

	| vector newAngle stepSize quantizedAngle rotationRange knobValue quantizedValue |
	rotationRange := self minAngle abs + self maxAngle.



	vector := aPoint - self centerPosition.
	newAngle := (0 @ -1 angleWith: vector) radiansToDegrees.
	"map angle to a value within the min and max range"
	knobValue := newAngle / rotationRange
	             * (self maxValue - self minValue) + self minValue.

	"Quantize the knobValue to the nearest step"
	quantizedValue := (knobValue / self stepValue) rounded
	                  * self stepValue.

	"Quantize the new angle to the nearest step"
	quantizedAngle := quantizedValue - self minValue
	                  / (self maxValue - self minValue) * rotationRange.
 
	self angle: quantizedAngle
]

{ #category : 'accessing' }
ICKnob >> currentLabel [ 

	^ currentLabel 
]

{ #category : 'accessing' }
ICKnob >> currentValue [

	^ currentValue
]

{ #category : 'accessing' }
ICKnob >> currentValue: aNumber [

|  roundedValue |
  roundedValue :=  aNumber roundTo: self stepValue .
	currentValue :=roundedValue .
	self callBack ifNotNil: [ :c | c value: currentValue ].
	self currentLabel text:
		((roundedValue printShowingDecimalPlaces: 3) asRopedText attributes:
			 { (BlTextForegroundAttribute paint: self valueColor) })
]

{ #category : 'accessing' }
ICKnob >> diameter [

	^ diameter
]

{ #category : 'accessing' }
ICKnob >> diameter: aNumber [
	diameter := aNumber.
	knob ifNotNil: [ self applySize ]   "no-op during initialize, before elements exist"
]

{ #category : 'accessing' }
ICKnob >> disk [

	^ disk
]

{ #category : 'accessing' }
ICKnob >> disk: anElement [

	disk := anElement 
]

{ #category : 'accessing' }
ICKnob >> diskColor [ 
	^ (Color cyan)
]

{ #category : 'accessing' }
ICKnob >> diskSize [       
 ^ self outerRingSize
]

{ #category : 'api - operations' }
ICKnob >> doOperations [ 
self knob transformDo: [ :t | t rotateBy: angle ].
	self knob zIndex: 100.
	self disk geometry endAngle: angle - 90.
	self currentValue: self angleToValue
]

{ #category : 'accessing' }
ICKnob >> dragAt: aPoint [
	"Like clickAt:, but a drag stops at the ends: when the short way from the knob to the pointer crosses the gap at the bottom, the knob stays at the end on its side instead of flipping between min and max"

	| pointerAngle |
	pointerAngle := (0 @ -1 angleWith: aPoint - self centerPosition) radiansToDegrees.
	pointerAngle >= 180 ifTrue: [ pointerAngle := pointerAngle - 360 ].
	(pointerAngle - self angle) abs > 180
		ifTrue: [
			self angle: (self angle >= 0
					 ifTrue: [ self maxAngle ]
					 ifFalse: [ self minAngle ]) ]
		ifFalse: [ self clickAt: aPoint ]
]

{ #category : 'accessing' }
ICKnob >> fontSz [          
^ self diameter / 5
]

{ #category : 'initialization' }
ICKnob >> initialize [

	super initialize.
	self initializeDefaultValues.
	self initializeGeometry.
	self initializeEvents.
	self initializeOuterRing.
	self initializeValueLabels.
	self initializeDisks.
	self applySize.                    "<- new: first sizing pass"
	self setValue: self minValue.
	self position: 0 @ 0
]

{ #category : 'accessing' }
ICKnob >> initializeDefaultValues [

	minValue := 0.
	maxValue := 100.
	stepValue := 0.01.
	diameter := 60.
	minAngle := -135.
	maxAngle := 135
]

{ #category : 'initialization' }
ICKnob >> initializeDisk [

	self disk: (BlElement new
			 background: self diskColor;
			 geometry: (BlAnnulusSectorGeometry new
					  startAngle: -225;
					  endAngle: -210;
					  innerRadius: 0.83;
					  outerRadius: 1);
			 constraintsDo: [ :c |
				 c frame horizontal alignCenter.
				 c frame vertical alignCenter ]).

	self addChild: self disk
]

{ #category : 'initialization' }
ICKnob >> initializeDisks [

	self initializeDisk.
]

{ #category : 'accessing' }
ICKnob >> initializeEvents [

	self addEventHandlerOn: BlKeyDownEvent do: [ :e |
		e key name = #LEFT ifTrue: [
			self angle: self angle - 15
			"self knob transformDo: [ :t |
				self angle: self angle - 15.
				t rotateBy: angle ]" ].
		e key name = #RIGHT ifTrue: [
			self angle: self angle + 15.
			"self knob transformDo: [ :t |
				self angle: self angle + 15
				t rotateBy: angle ]" ] ].
	self
		addEventHandlerOn: BlClickEvent
		do: [ :e | self clickAt: e position ].
	self addEventHandlerOn: BlDragStartEvent do: [ :event |
		event consumed: true.
		self clickAt: event position ].
	self
		addEventHandlerOn: BlDragEvent
		do: [ :event | self dragAt: event position ].
	self requestFocus
]

{ #category : 'initialization' }
ICKnob >> initializeGeometry [

	self background: self backColor.
	self clipChildren: false.
	self layout: BlFrameLayout new.

	self knob: (BlElement new
			 geometry: BlCircleGeometry new;
			 clipChildren: false;
			 background: self knobColor;
			 constraintsDo: [ :c |
				 c frame horizontal alignCenter.
				 c frame vertical alignCenter ]).

	self addChild: self knob.

	marker := BlElement new
		          background: self markerColor;
		          zIndex: 100.

	self knob addChild: marker
]

{ #category : 'initialization' }
ICKnob >> initializeLabel [

	inputLabel := BlTextElement new.
	inputLabel text: (self inputText asRopedText attributes:
			 { (BlTextForegroundAttribute paint: self textColor) }).
	inputLabel text fontSize: self fontSz.
	inputLabel text bold.
	inputLabel constraintsDo: [ :c |
		c frame horizontal alignCenter.
		c frame vertical alignTop ].
	"inputLabel transformDo: [ :t | t translateBĀ: 0 @ 10 ]."
	self addChild: inputLabel
]

{ #category : 'initialization' }
ICKnob >> initializeOuterRing [

	outerRing := BlElement new
		             background: self outerRingColor;
		             geometry: (BlAnnulusSectorGeometry new
				              startAngle: 135;
				              endAngle: 45;
				              innerRadius: 0.83;
				              outerRadius: 1);
		             constraintsDo: [ :c |
				             c frame horizontal alignCenter.
				             c frame vertical alignCenter ].

	self addChild: outerRing
]

{ #category : 'initialization' }
ICKnob >> initializeValueLabels [

	minLabel := BlTextElement new
		            text: (self minValue asRopedText attributes:
					             { (BlTextForegroundAttribute paint: self textColor) });
		            constraintsDo: [ :c |
			            c frame horizontal alignLeft.
			            c frame vertical alignBottom ].

	maxLabel := BlTextElement new
		            text: (self maxValue asRopedText attributes:
					             { (BlTextForegroundAttribute paint: self textColor) });
		            constraintsDo: [ :c |
			            c frame horizontal alignRight.
			            c frame vertical alignBottom ].

	currentLabel := BlTextElement new
		                text: (self currentValue asRopedText attributes:
					                 { (BlTextForegroundAttribute paint: self valueColor) });
		                constraintsDo: [ :c |
			                c frame horizontal alignCenter.
			                c frame vertical alignBottom ].

	self addChild: minLabel.
	self addChild: currentLabel.
	self addChild: maxLabel
]

{ #category : 'accessing' }
ICKnob >> inputText [
	^ inputText.

]

{ #category : 'accessing' }
ICKnob >> inputText: aString [
	inputText := aString.

]

{ #category : 'accessing' }
ICKnob >> knob [ 

	^ knob 
]

{ #category : 'accessing' }
ICKnob >> knob: anElement [

	knob := anElement 
]

{ #category : 'accessing' }
ICKnob >> knobColor [
	^(Color veryDarkGray)
]

{ #category : 'accessing' }
ICKnob >> knobSize [       
 ^ self diameter
]

{ #category : 'accessing' }
ICKnob >> marker [ 
^ marker
]

{ #category : 'accessing' }
ICKnob >> markerColor [
	^(Color white)
]

{ #category : 'accessing' }
ICKnob >> maxAngle [

	^ maxAngle
]

{ #category : 'accessing' }
ICKnob >> maxAngle: aNumber [

	maxAngle := aNumber 
]

{ #category : 'accessing' }
ICKnob >> maxLabel [ 

	^ maxLabel 
]

{ #category : 'accessing' }
ICKnob >> maxValue [

	^ maxValue
]

{ #category : 'accessing' }
ICKnob >> maxValue: aNumber [

	maxValue := aNumber.
	maxLabel text: ((maxValue asFloat round:3 )asRopedText attributes: { (BlTextForegroundAttribute
paint: self textColor) })
]

{ #category : 'accessing' }
ICKnob >> minAngle [ 

	^ minAngle 
]

{ #category : 'accessing' }
ICKnob >> minAngle: aNumber [

	minAngle := aNumber
]

{ #category : 'accessing' }
ICKnob >> minLabel [ 

	^ minLabel 
]

{ #category : 'accessing' }
ICKnob >> minValue [

	^ minValue 
]

{ #category : 'accessing' }
ICKnob >> minValue: aNumber [

	minValue := aNumber.
	minLabel text: ((minValue asFloat round:3 ) asRopedText attributes: { (BlTextForegroundAttribute
paint: self textColor) })
]

{ #category : 'ui building' }
ICKnob >> openForParam: aString dsp: aDsp [

	| index space spaceExtent |
	spaceExtent := self diameter * 2.
	space := BlSpace new extent: spaceExtent @ spaceExtent.
	index := aDsp getParamIndex: aString.
	space root background: Color black.
	space root addChild: self.
	"the parameter must exist!!"
	index = -1
		ifTrue: [
			^ Error new signal:
				  'Parameter named ' , aString , ' does not exist!!' ]
		ifFalse: [
			self
				minValue: (aDsp getParamMin: index);
				maxValue: (aDsp getParamMax: index);
				inputText: aString;
				callBack: [ :i | aDsp setValue: i parameter: aString ].
			space show ]
]

{ #category : 'accessing' }
ICKnob >> outerRing [ 
^ outerRing
]

{ #category : 'accessing' }
ICKnob >> outerRingColor [
	^(Color darkGray )
]

{ #category : 'accessing' }
ICKnob >> outerRingSize [  
 ^ self diameter * 5 / 3
]

{ #category : 'api - bounds' }
ICKnob >> position: aPoint [

	super position: aPoint.
	self whenLayoutedDoOnce: [ self centerPosition: self positionInSpace + (self extent / 2) ]
]

{ #category : 'initialization' }
ICKnob >> resetSize [ 
	"Back to the natural size defined by my class."

	self diameter: self class  defaultDiameter
]

{ #category : 'initialization' }
ICKnob >> setToMax [

	self setValue: self maxValue.
]

{ #category : 'initialization' }
ICKnob >> setToMin [ 

	self setValue: self minValue.
]

{ #category : 'initialization' }
ICKnob >> setValue: aNumber [

	|newAngle|
	newAngle := self valueToAngle: aNumber.
	self angle: newAngle.
]

{ #category : 'accessing' }
ICKnob >> stepValue [

	^ stepValue
]

{ #category : 'accessing' }
ICKnob >> stepValue: aNumber [

	stepValue := aNumber
]

{ #category : 'accessing' }
ICKnob >> textColor [
	^Color white.
]

{ #category : 'accessing' }
ICKnob >> valueColor [
	^Color white.
]

{ #category : 'api - operations' }
ICKnob >> valueToAngle: aNumber [

	| normalized mapped |
	normalized := aNumber - self minValue
	              / (self maxValue - self minValue).
	mapped := normalized * (self maxAngle - self minAngle)
	          + self minAngle.
	^ mapped 
]

{ #category : 'accessing' }
ICKnob >> widgetSize [      ^ self diameter * 8 / 3
]
