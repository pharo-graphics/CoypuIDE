"
I hold an `ICAudioDisplay` with the controls to look around it, in the colours of the PhTX81Z panel: a toolbar to scroll left and right and to zoom in and out, and a scrollbar under the screen showing which part of the waveform is in view.

- `<<` `<` `>` `>>` move to the start, by half a screen, to the end
- `-` `+` zoom out and in by two, keeping the centre of the view; `FIT` shows everything
- drag or click the scrollbar; the mouse wheel / trackpad scrolls too

```
ICAudioViewer example.
(ICAudioViewer fromAiffFileName: '/path/to/file.aif') openInSpace.
(ICAudioViewer on: (ICAudioDisplay fromArray: #(0 0.5 -0.5 1 -1 0))) openInSpace.
```
"
Class {
	#name : 'ICAudioViewer',
	#superclass : 'BlElement',
	#instVars : [
		'display',
		'zoomLabel',
		'zoomInButton',
		'zoomOutButton',
		'track',
		'thumb'
	],
	#category : 'CoypuIDE-oscilloscope',
	#package : 'CoypuIDE',
	#tag : 'oscilloscope'
}

{ #category : 'example' }
ICAudioViewer class >> example [
	"a second of a decaying 220 Hz tone with a little vibrato: zoom in to see the cycles"

	<script>
	| data |
	data := (1 to: 48000) collect: [ :i |
		        | t |
		        t := i / 48000.0.
		        (2 * Float pi * 220 * t + (3 * (2 * Float pi * 5 * t) sin)) sin * (1 - t) * 0.9 ].
	(self on: (ICAudioDisplay fromArray: data)) openInSpace
]

{ #category : 'example' }
ICAudioViewer class >> exampleShort [

	<script>
	(self on: ICAudioDisplay new) openInSpace
]

{ #category : 'creation' }
ICAudioViewer class >> fromAiffFileName: anAiffFileName [

	^ self on: (ICAudioDisplay fromAiffFileName: anAiffFileName)
]

{ #category : 'creation' }
ICAudioViewer class >> on: anAudioDisplay [

	^ self new display: anAudioDisplay
]

{ #category : 'colours' }
ICAudioViewer >> buttonColor [

	^ Color fromHexString: '3a3530'
]

{ #category : 'colours' }
ICAudioViewer >> buttonHoverColor [

	^ Color fromHexString: '4a433d'
]

{ #category : 'building' }
ICAudioViewer >> buttonLabeled: aString width: aNumber action: aBlock [

	| button |
	button := BlElement new.
	button
		extent: aNumber @ self toolbarHeight;
		geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
		background: self buttonColor;
		border: (BlBorder paint: self edgeColor width: 1);
		layout: BlFrameLayout new;
		addChild: (self centered: (self textElement: aString color: self printColor size: 12));
		addEventHandlerOn: BlClickEvent do: [ :event |
			event consume.
			aBlock value.
			self refreshControls ];
		addEventHandlerOn: BlMouseEnterEvent do: [ :event | button background: self buttonHoverColor ];
		addEventHandlerOn: BlMouseLeaveEvent do: [ :event | button background: self buttonColor ].
	^ button
]

{ #category : 'building' }
ICAudioViewer >> centered: anElement [

	^ anElement constraintsDo: [ :c |
		  c frame horizontal alignCenter.
		  c frame vertical alignCenter ]
]

{ #category : 'accessing' }
ICAudioViewer >> display [

	^ display
]

{ #category : 'accessing' }
ICAudioViewer >> display: anAudioDisplay [

	display := anAudioDisplay.
	self removeChildren.
	self addChildren: {
			self newToolbar.
			display.
			self newScrollbar }.
	display addEventHandlerOn: BlMouseWheelEvent do: [ :event | self scrollWheel: event ].
	self extent: self preferredExtent.
	self refreshControls
]

{ #category : 'colours' }
ICAudioViewer >> edgeColor [

	^ Color fromHexString: '4a433d'
]

{ #category : 'initialization' }
ICAudioViewer >> initialize [

	super initialize.
	self background: self panelColor.
	self padding: (BlInsets all: 8).
	self layout: BlLinearLayout vertical
]

{ #category : 'building' }
ICAudioViewer >> newScrollbar [

	thumb := BlElement new
		         geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
		         background: self printDimColor;
		         preventMouseEvents;
		         yourself.
	track := BlElement new
		         extent: display x @ self scrollbarHeight;
		         geometry: (BlRoundedRectangleGeometry cornerRadius: 4);
		         background: (Color fromHexString: '1f1c1a');
		         border: (BlBorder paint: self edgeColor width: 1);
		         margin: (BlInsets top: self spacing);
		         addChild: thumb;
		         yourself.
	track
		addEventHandlerOn: BlMouseDownEvent do: [ :event |
			event consume.
			self scrollTrackTo: event localPosition x ];
		addEventHandlerOn: BlDragStartEvent do: [ :event | event consume ];
		addEventHandlerOn: BlDragEvent do: [ :event |
			event consume.
			self scrollTrackTo: event localPosition x ].
	^ track
]

{ #category : 'building' }
ICAudioViewer >> newToolbar [

	| spacer |
	spacer := BlElement new constraintsDo: [ :c |
		          c horizontal matchParent.
		          c vertical exact: 1 ].
	zoomLabel := BlElement new
		             extent: 80 @ self toolbarHeight;
		             geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
		             background: display lcdLight;
		             border: (BlBorder paint: (Color fromHexString: '1f1c1a') width: 2);
		             layout: BlFrameLayout new;
		             yourself.
	zoomOutButton := self buttonLabeled: '-' width: 34 action: [ display zoomOut ].
	zoomInButton := self buttonLabeled: '+' width: 34 action: [ display zoomIn ].
	^ BlElement new
		  layout: BlLinearLayout horizontal;
		  margin: (BlInsets bottom: self spacing);
		  constraintsDo: [ :c |
			  c horizontal exact: display x.
			  c vertical exact: self toolbarHeight ];
		  addChildren: (self spacedOut: {
				  (self buttonLabeled: '<<' width: 40 action: [ display scrollToFraction: 0 ]).
				  (self buttonLabeled: '<' width: 34 action: [ display scrollBy: -0.5 ]).
				  (self buttonLabeled: '>' width: 34 action: [ display scrollBy: 0.5 ]).
				  (self buttonLabeled: '>>' width: 40 action: [ display scrollToFraction: 1 ]).
				  spacer.
				  zoomOutButton.
				  zoomLabel.
				  zoomInButton.
				  (self buttonLabeled: 'FIT' width: 48 action: [ display zoomToFit ]) });
		  yourself
]

{ #category : 'opening' }
ICAudioViewer >> openInSpace [
	"a window exactly my size"

	| space |
	space := self inSpace.
	space title: 'Audio'.
	space extent: self preferredExtent.
	space show.
	^ space
]

{ #category : 'colours' }
ICAudioViewer >> panelColor [
	"PhTX81ZTheme panel"

	^ Color fromHexString: '2d2925'
]

{ #category : 'geometry' }
ICAudioViewer >> preferredExtent [
	"toolbar, display and scrollbar stacked, with the padding around them"

	^ (self padding left * 2 + display x)
	  @ (self padding top * 2 + self toolbarHeight + display y + self scrollbarHeight + (2 * self spacing))
]

{ #category : 'colours' }
ICAudioViewer >> printColor [
	"PhTX81ZTheme print, the cream lettering"

	^ Color fromHexString: 'e6dcc3'
]

{ #category : 'colours' }
ICAudioViewer >> printDimColor [

	^ Color fromHexString: 'a99f88'
]

{ #category : 'updating' }
ICAudioViewer >> refreshControls [
	"zoom readout, scrollbar thumb, buttons that can do nothing look dimmed"

	| zoom thumbWidth inner |
	zoom := display zoom.
	zoomLabel removeChildren.
	zoomLabel addChild: (self centered: (self
				  textElement: 'ZOOM x' , (zoom = zoom rounded
						   ifTrue: [ zoom rounded printString ]
						   ifFalse: [ zoom printShowingDecimalPlaces: 1 ])
				  color: display traceColor
				  size: 12)).
	inner := display x - 4.
	thumbWidth := (inner * display visibleFraction max: 24) min: inner.
	thumb
		extent: thumbWidth @ (self scrollbarHeight - 4);
		position: 2 + (inner - thumbWidth * display scrollFraction) @ 2.
	zoomInButton opacity: (display canZoomIn ifTrue: [ 1 ] ifFalse: [ 0.4 ]).
	zoomOutButton opacity: (display canZoomOut ifTrue: [ 1 ] ifFalse: [ 0.4 ])
]

{ #category : 'scrolling' }
ICAudioViewer >> scrollTrackTo: anX [
	"put the centre of the thumb under the pointer"

	| free |
	free := track width - thumb width.
	free > 0 ifTrue: [ display scrollToFraction: anX - (thumb width / 2) / free ].
	self refreshControls
]

{ #category : 'scrolling' }
ICAudioViewer >> scrollWheel: anEvent [

	| v delta |
	anEvent consume.
	v := anEvent vector.
	delta := v x isZero
		         ifTrue: [ v y ]
		         ifFalse: [ v x ].
	delta isZero ifTrue: [ ^ self ].
	display scrollBy: delta sign negated * 0.05.
	self refreshControls
]

{ #category : 'geometry' }
ICAudioViewer >> scrollbarHeight [

	^ 12
]

{ #category : 'building' }
ICAudioViewer >> spacedOut: anArray [
	"a gap after every element but the last; BlLinearLayout's cellSpacing would also pad both ends"

	anArray allButLast do: [ :each | each margin: (BlInsets right: self spacing) ].
	^ anArray
]

{ #category : 'geometry' }
ICAudioViewer >> spacing [

	^ 6
]

{ #category : 'building' }
ICAudioViewer >> textElement: aString color: aColor size: aNumber [

	^ BlTextElement new
		  text: (aString asRopedText
				   foreground: aColor;
				   fontSize: aNumber);
		  preventMouseEvents;
		  yourself
]

{ #category : 'geometry' }
ICAudioViewer >> toolbarHeight [

	^ 26
]
