*----------------------------------------
* BatchMan : Batch
*----------------------------------------

batNEXT0        =         $1710
batBACK0        =         $1720
batCANC0        =         $1730
batPOPUP        =         $1740
batREFR0        =         $1750

batNEXT1        =         $1810
batBACK1        =         $1820
batCANC1        =         $1830
batPATH1        =         $1840
batBROW1        =         $1850

batNEXT2        =         $1910
batBACK2        =         $1920
batCANC2        =         $1930
batPATH2        =         $1940
batBROW2        =         $1950

dcNEXT          =         $1A82
dcBACK          =         $1A81
dcCANC          =         $1A80
dcTEST          =         $1A44

*----------------------------------------
* MACROS
*----------------------------------------

@LOG_P	mac
	ldx	#^]1
	ldy	#]1
	jsr	doLOG_P
	<<<

@LOG_C	mac
	ldx	#^]1
	ldy	#]1
	jsr	doLOG_C
	<<<

@LOG_C1	mac
	ldx	#^]1
	ldy	#]1
	jsr	doLOG_C1
	<<<

@LOG_UNF	mac
	ldx	#^]1
	ldy	#]1
	jsr	doLOG_UNF
	<<<

*----------------------------------------
* Entry point for OPEN FILE
*----------------------------------------

newOPEN	PushWord	#120	; get Mac app
	PushWord	#43
	PushWord	#refIsResource
	PushLong	#loadSTR
	PushLong	#0
	PushLong	#0	; fileLIST
	PushLong	#replyMAC
	_SFGetFile2
	
	lda	replyMAC
	bne	newOPEN1
	rts

newOPEN1	PushWord	#160	; set IIgs appname
	PushWord	#40
	PushWord	#refIsResource
	PushLong	#saveSTR
	PushWord	#0
	PushLong	#sAPPLICATION
	PushLong	#replyAPP
	_SFPutFile2

	lda	replyAPP
	bne	newOPEN2
	rts

newOPEN2	jsr	meLOG	; create log file
	jsr	analyzeFILE	; convert file
	jsr	newLOG	; save log file
	rts

*--- Data

replyMAC	ds	2	; good
	ds	2	; fileType
	ds	4	; auxType
	ds	2	; nameRefDesc
	adrl	macPTR	; nameRef
	ds	2	; pathRefDesc
	adrl	macpathPTR	; pathRef

macPTR	dw	512
macPTR1	ds	510

macpathPTR	dw	512
macpathPTR1	ds	510

*---

replyAPP	ds	2	; good
	ds	2	; fileType
	ds	4	; auxType
	ds	2	; nameRefDesc
	adrl	appPTR	; nameRef
	ds	2	; pathRefDesc
	adrl	apppathPTR	; pathRef

appPTR	dw	512
appPTR1	ds	510

apppathPTR	dw	512
apppathPTR1	ds	510

*---

appDESTROY	dw	1
	adrl	apppathPTR1
	
*----------------------------------------
* Analyze file
*----------------------------------------

analyzeFILE	@LOG_C	#strOPENING
	@LOG_C1	#pathPTR1

	jsl	GSOS	; open the file
	dw	$2010
	adrl	macOPEN
	bcc	af_1
	
	@LOG_C	#errMACOPEN
	rts

af_1	lda	macEOF	; check resource fork size
	ora	macEOF+2
	bne	af_2

	@LOG_C	#errNORESFORK
	rts

af_2	ldx	macEOF+2	; get memory to read file
	stx	macREAD+10
	ldy	macEOF
	sty	macREAD+8
	jsr	makeHANDLE
	bcc	af_3
	
	@LOG_C	#errMEMORY
	rts

af_3	lda	macOPEN+2	; set file ID
	sta	macREAD+2
	sta	macCLOSE+2

	ldy	ptrADDRESS	; set data buffer
	sty	macREAD+4
	ldx	ptrADDRESS+2
	stx	macREAD+6

	jsl	GSOS	; read resource fork
	dw	$2012
	adrl	macREAD
	bcc	af_4

	@LOG_C	#errMACREAD
	rts

af_4	jsl	GSOS	; close file
	dw	$2014
	adrl	macCLOSE
	bcc	af_5
	
	@LOG_C	#errMACCLOSE
	rts

af_5	lda	ptrADDRESS	; set pointers
	sta	dpMAC
	clc
	adc	macEOF
	sta	ptrEOF
	lda	ptrADDRESS+2
	sta	dpMAC+2
	adc	macEOF+2
	sta	ptrEOF+2

*--- Check Mac resource fork - Everything is LITTLE ENDIAN

	ldy	#2
	lda	[dpMAC],y
	clc
	ldy	#10
	adc	[dpMAC],y
	ldy	#6
	cmp	[dpMAC],y
	beq	af_6

	@LOG_C	#errNOMACFORK
	rts

*--- We can create our IIgs application

af_6	jsl	GSOS	; try to delete it!
	dw	$2002
	adrl	appDESTROY
	
	PushLong	#$DB07
	PushWord	#$00B3
	PushWord	#$00C3
	PushLong	#apppathPTR1
	_CreateResourceFile
	bcc	af_7

	@LOG_C	#errRESFILE
	rts

af_7	pha		; space
	PushWord	#0	; openAccess (use value from above, ie. R/W)
	PushLong	#0	; resourceMapPtr
	PushLong	#apppathPTR1	; path to application
	_OpenResourceFile
	pla
	bcc	af_8
	
	@LOG_C	#errOPENRESFILE
	rts

*--- Set pointers to resource data and resource map

af_8	sta	fileID	; ID of open resource file

	ldy	#2
	lda	[dpMAC],y
	xba
	clc
	adc	dpMAC
	sta	ptrDATA
	sta	dpDATA
	lda	[dpMAC]
	xba
	adc	dpMAC+2
	sta	ptrDATA+2
	sta	dpDATA+2

	ldy	#6	; resource map
	lda	[dpMAC],y
	xba
	clc
	adc	dpMAC
	sta	ptrMAP
	sta	dpMAP
	ldy	#4
	lda	[dpMAC],y
	xba
	adc	dpMAC+2
	sta	ptrMAP+2
	sta	dpMAP+2

*--- Set resource type list pointer

	ldy	#24	; offset from beginning of map to resource type list
	lda	[dpMAP],y
	xba
	clc
	adc	dpMAP
	sta	dpTYPELIST
	sta	ptrTYPELIST
	lda	#0
	adc	dpMAP+2
	sta	dpTYPELIST+2
	sta	ptrTYPELIST+2

*--- Set resource name list pointer

	ldy	#26	; offset from beginning of map to resource name list
	lda	[dpMAP],y
	xba
	clc
	adc	dpMAP
	sta	dpNAMELIST
	sta	ptrNAMELIST
	lda	#0
	adc	dpMAP+2
	sta	dpNAMELIST+2
	sta	ptrNAMELIST+2

*--- Print number of types in map (+1)

	@LOG_C	#strNBTYPES

	lda	[dpTYPELIST]
	xba
	inc
	sta	nbTYPES
	sta	nbTYPES_SAVE
	jsr	hexIT

*--- Print resource type list

	@LOG_C	#strHTYPELIST

	lda	nbTYPES	; mon index
	sta	I
	
	lda	dpTYPELIST	; type list begins at +2
	clc
	adc	#2
	sta	dpTYPELIST
	lda	dpTYPELIST+2
	adc	#0
	sta	dpTYPELIST+2
	
]lp	@LOG_P	#strRETURN

	ldx	dpTYPELIST+2	; print resource type
	ldy	dpTYPELIST
	jsr	doLOG_UNF

	@LOG_P	#strSPACE	; print number of resources of this type
	ldy	#iRT_COUNT
	lda	[dpTYPELIST],y
	xba
	inc
	jsr	hexIT

	@LOG_P	#strSPACE	; print offset from beginning of resource type
	ldy	#iRT_OFFSET	; list to reference list for this type
	lda	[dpTYPELIST],y
	xba
	jsr	hexIT

	lda	dpTYPELIST	; next entry
	clc
	adc	#iRT_SIZE
	sta	dpTYPELIST
	lda	dpTYPELIST+2
	adc	#0
	sta	dpTYPELIST+2
	
	dec	I	; next type
	bne	]lp	; loop

*--- Print resource name list

	@LOG_C	#strHNAMELIST

]lp	@LOG_P	#strRETURN

	ldx	dpNAMELIST+2
	ldy	dpNAMELIST
	jsr	doLOG_P
	
	lda	[dpNAMELIST]	; get string length
	and	#$ff	; set new pointer
	inc		; for the length byte
	clc
	adc	dpNAMELIST
	sta	dpNAMELIST
	lda	#0
	adc	dpNAMELIST+2
	sta	dpNAMELIST+2

	cmp	ptrEOF+2	; check end of file
	bcc	]lp
	lda	dpNAMELIST
	cmp	ptrEOF
	bcc	]lp

*--- Create all required rResName resources

	@LOG_C	#strRESNAME
	jsr	createRESNAMES

*--- Ask information for each type of resources of the engine

	lda	#rACHR
	ldx	#^strACHR	; ACHR
	ldy	#strACHR
	jsr	showINFO

	lda	#rACOD
	ldx	#^strACOD	; ACOD
	ldy	#strACOD
	jsr	showINFO

	lda	#rAOBJ
	ldx	#^strAOBJ	; AOBJ
	ldy	#strAOBJ
	jsr	showINFO

	lda	#rASCN
	ldx	#^strASCN	; ASCN
	ldy	#strASCN
	jsr	showINFO

	lda	#rASND
	ldx	#^strASND	; ASND
	ldy	#strASND
	jsr	showINFO

	lda	#rATXT
	ldx	#^strATXT	; ATXT
	ldy	#strATXT
	jsr	showINFO

	lda	#rGCOD
	ldx	#^strGCOD	; GCOD
	ldy	#strGCOD
	jsr	showINFO

	lda	#rPatternList
	ldx	#^strPATT	; PATT
	ldy	#strPATT
	jsr	showINFO

	lda	#rVERS
	ldx	#^strVERS	; VERS
	ldy	#strVERS
	jsr	showINFO

*--- The end!

	jsr	saveRESNAMES	; save resnames on disk
	jsr	disposeRESNAMES	; dispose handles
	
	PushWord	fileID	; close resource files
	_CloseResourceFile

	@LOG_C	#strDONE	; we're done!
	rts

*----------------------------------------
* Show information of a resource type
*----------------------------------------

showINFO	sty	Second	; save pointer to string
	stx	Second+2
	sta	resourceTYPE	; and resource type

	@LOG_C	#strREFHEADER	; print header
	ldx	Second+2
	ldy	Second
	jsr	doLOG_UNF
	
	ldx	Second+2	; search for the resource type
	ldy	Second
	jsr	findRESOURCETYPE
	bcc	showINFO_1	; found
	
	@LOG_C	#strNORESFOUND	; not found
	sec
	rts

*--- Print number of resources

showINFO_1	jsr	getREFERENCELIST
	jsr	getRESOURCETYPECOUNT
	sta	J	; save resource count

	@LOG_C	#strREFCOUNT	; print number of resources
	lda	J
	jsr	hexIT

*--- Print details of all resources of curent type

	@LOG_C	#strREFLIST
	
	lda	#1	; start at index 1
	sta	I
	
]lp	@LOG_P	#strRETURN
	
	lda	I	; get address of resource entry
	jsr	getRESOURCEENTRYPOINTER

	ldy	#iRE_ID	; print resource ID
	lda	[dpRESOURCEENTRY],y
	xba
	sta	resourceID
	stz	resourceID+2	; force 0
	jsr	hexIT

	@LOG_P	#strSPACE	; print the resource address
	jsr	getRESOURCEPOINTER
	lda	dpRESOURCE+2
	jsr	hexIT
	lda	dpRESOURCE
	jsr	hexIT

	@LOG_P	#strSPACE	; print the resource length
	ldy	#iRES_LENGTH
	lda	[dpRESOURCE],y
	xba
	sta	resourceLENGTH+2
	jsr	hexIT
	ldy	#iRES_LENGTH+2
	lda	[dpRESOURCE],y
	xba
	sta	resourceLENGTH
	jsr	hexIT
	
	@LOG_P	#strSPACE	; print the resource name
	jsr	getRESOURCENAMEPOINTER
	bcs	showINFO_2	; resource name does not exist
	jsr	doLOG_P	; resource name exists
	jsr	saveRESNAME	; save named resource

showINFO_2	jsr	prepareRESOURCE	; ...the standard one
	
showINFO_4	inc	I	; next entry, please
	lda	I
	cmp	J
	bcc	]lp
	beq	]lp

	PushWord	fileID	; force a refresh of the resource file
	_UpdateResourceFile
	rts		; we're done, return

*----------------------------------------
* Misc routines
*----------------------------------------

*-------------------------------
* DISPOSE NAMED RESOURCES HANDLES
*-------------------------------

disposeRESNAMES	PushLong	haBD01
	_DisposeHandle
	PushLong	haBD02
	_DisposeHandle
	PushLong	haBD03
	_DisposeHandle
	PushLong	haBD04
	_DisposeHandle
	PushLong	haBD05
	_DisposeHandle
	PushLong	haBD06
	_DisposeHandle
	PushLong	haBD07
	_DisposeHandle
	PushLong	haBD08
	_DisposeHandle
	rts

*-------------------------------
* CREATE ALL NAMED RESOURCES
*-------------------------------

createRESNAMES	jsr	createRESNAME
	sty	haBD01
	stx	haBD01+2

	jsr	createRESNAME
	sty	haBD02
	stx	haBD02+2

	jsr	createRESNAME
	sty	haBD03
	stx	haBD03+2

	jsr	createRESNAME
	sty	haBD04
	stx	haBD04+2

	jsr	createRESNAME
	sty	haBD05
	stx	haBD05+2

	jsr	createRESNAME
	sty	haBD06
	stx	haBD06+2

	jsr	createRESNAME
	sty	haBD07
	stx	haBD07+2

	jsr	createRESNAME
	sty	haBD08
	stx	haBD08+2
	rts

*---

createRESNAME	pha		; create an empty handle
	pha
	PushLong	#sizeNRDATA	; length
	PushWord	myID	; then ask for memory
	PushWord	#%00000000_00001100	; not blocked, not fixed, no special memory, page aligned
	PushLong	#0
	_NewHandle
	pla
	sta	haRESNAME
	pla
	sta	haRESNAME+2
	
	PushLong	#defaultNRDATA	; copy default data
	PushLong	haRESNAME	; to the handle
	PushLong	#sizeNRDATA	; 12 bytes...
	_PtrToHand

	ldy	haRESNAME
	ldx	haRESNAME+2
	rts

*-------------------------------
* SAVE NAMED RESOURCES ON DISK
*-------------------------------

saveRESNAMES	ldx	#rACHR	; ACHR
	jsr	addRESNAME
	ldx	#rACOD	; ACOD
	jsr	addRESNAME
	ldx	#rAOBJ	; AOBJ
	jsr	addRESNAME
	ldx	#rASCN	; ASCN
	jsr	addRESNAME
	ldx	#rASND	; ASND
	jsr	addRESNAME
	ldx	#rATXT	; ATXT
	jsr	addRESNAME
	ldx	#rGCOD	; GCOD
	jsr	addRESNAME
	ldx	#rVERS	; VERS
	jsr	addRESNAME
	
	PushWord	fileID	; force a refresh of the resource file
	_UpdateResourceFile
	rts

*--- Create one rResName resource

addRESNAME	stx	resourceTYPE	; save type

	txa		; BD01
	and	#$ff	; 01
	dec		; 00
	asl
	asl		; *4
	tay
	lda	haBD01+2,y
	sta	haRESNAME+2
	lda	haBD01,y
	sta	haRESNAME

	pha		; check size
	pha
	PushLong	haRESNAME
	_GetHandleSize
	ply
	plx
	cpy	#sizeNRDATA	; if len = 6 then exit
	bne	addRESNAME_1	; without saving the
	cpx	#0	; rResName resource
	beq	addRESNAME_2

addRESNAME_1	PushLong	haRESNAME
	PushWord	#$0000
	PushWord	#rResName
	PushWord	#1	; ID is $0001.type
	PushWord	resourceTYPE
	_AddResource
addRESNAME_2	rts

*---

sizeNRDATA	=	6
defaultNRDATA	dw	$0001	; 2 versNum
	adrl	0	; 4 nameCount

haRESNAME	ds	4

*-------------------------------
* SAVE A NAMED RESOURCE
*-------------------------------

saveRESNAME	lda	resourceID	; check ID = 0
	ora	resourceID+2
	bne	saveRESNAME_1
	
	inc	resourceID+2	; now ID = +$10000

* As it does not work, I'll update the rResName myself...
*	PushWord	resourceTYPE
*	PushLong	resourceID
*	pei	dpRESOURCENAME+2
*	pei	dpRESOURCENAME
*	_RMSetResourceName
*

* 1. Set my memory handle

saveRESNAME_1	lda	resourceTYPE	; for my types only...
	and	#$ff00
	cmp	#$bd00
	beq	saveRESNAME_2
	rts

saveRESNAME_2	lda	resourceTYPE
	and	#$ff
	dec
	asl
	asl
	tax
	ldy	haBD01,x
	sty	haNAME
	lda	haBD01+2,x
	sta	haNAME+2
	tax
	
* 2. Get its size

	pha
	pha
	phx
	phy
	_GetHandleSize
	pla
	sta	sizeNAME
	pla
	sta	sizeNAME+2

* 3. Calculate its new size

	lda	[dpRESOURCENAME]
	and	#$ff	; newsize += string length + 5
	clc
	adc	#5	; string length byte (1) + resID (4)
	sta	newsizeNAME
	stz	newsizeNAME+2

	lda	sizeNAME
	clc
	adc	newsizeNAME
	sta	newsizeNAME
	
	lda	sizeNAME+2
	adc	newsizeNAME+2
	sta	newsizeNAME+2
	
* 4. Set the new size

	PushLong	newsizeNAME
	PushLong	haNAME
	_SetHandleSize

* 5. Lock it

	PushLong	haNAME
	_HLock
	
* 6. Get its pointer

	lda	haNAME
	sta	Arrivee
	lda	haNAME+2
	sta	Arrivee+2
	
	lda	[Arrivee]	; handle -> pointer
	tax
	ldy	#2
	lda	[Arrivee],y
	sta	Arrivee+2
	stx	Arrivee

* 9. Increase the number of entries

	ldy	#2	; nameCount
	lda	[Arrivee],y
	clc
	adc	#1
	sta	[Arrivee],y
	iny
	iny
	lda	[Arrivee],y
	adc	#0
	sta	[Arrivee],y

* 10. Move the destination pointer to the end of the resource

	lda	Arrivee
	clc
	adc	sizeNAME
	sta	Arrivee
	lda	Arrivee+2
	adc	sizeNAME+2
	sta	Arrivee+2

* 11. Add the namedResID

	lda	resourceID
	sta	[Arrivee]
	ldy	#2
	lda	resourceID+2
	sta	[Arrivee],y

* 12. Move the pointer again to copy the string

	lda	Arrivee
	clc
	adc	#4
	sta	Arrivee
	lda	Arrivee+2
	adc	#0
	sta	Arrivee+2

* 13. Copy the string

	sep	#$30
	lda	[dpRESOURCENAME]
	tax		; the length

	ldy	#0
]lp	lda	[dpRESOURCENAME],y
	sta	[Arrivee],y
	iny
	dex
	bpl	]lp
	
	rep	#$30

* 14. Unlock it

	PushLong	haNAME
	_HUnlock
	
* 15. Done

	rts

*---

haNAME	ds	4	; handle to rResName
sizeNAME	ds	4	; current size of handle
newsizeNAME	ds	4	; new size of handle

*-------------------------------
* PREPARE IIGS RESOURCE
*-------------------------------

prepareRESOURCE	lda	resourceTYPE	; check which handler to use
	cmp	#rPatternList
	bne	pr_1
	
	jsr	convertPATTERNS	; the specific rPatternList or...
	rts

pr_1	cmp	#rGCOD	; decode BASIC
	beq	pr_2
	cmp	#rACOD
	bne	pr_3

pr_2	jsr	decodeBASIC

pr_3	lda	dpRESOURCE	; push pointer to resource data
	clc
	adc	#iRES_DATA
	tay
	lda	dpRESOURCE+2
	adc	#0
	pha
	phy

	ldx	resourceLENGTH+2
	ldy	resourceLENGTH
	jsr	resHANDLE	; create the handle

	PushLong	haRESOURCE	; move the data to the handle
	PushLong	resourceLENGTH
	_PtrToHand		; and jump below...
	
*-------------------------------
* SAVE IIGS RESOURCE
*-------------------------------

saveRESOURCE	lda	resourceID	; check ID = 0
	ora	resourceID+2
	bne	saveRESOURCE_1
	
	inc	resourceID+2	; now ID = +$10000

saveRESOURCE_1	PushLong	haRESOURCE	; save resource
	PushWord	#rAttributes
	PushWord	resourceTYPE
	PushLong	resourceID
	_AddResource
	rts
	
*-------------------------------
* PRINT 16-BIT HEXA
*-------------------------------

hexIT	pha
	pha
	pha
	_HexIt
	pla
	sta	strHEX
	pla
	sta	strHEX+2

	@LOG_C	#strHEX
	rts

*---

strHEX	ds	5	; 4 + trailing 0

*-------------------------------
* DECODE A BASIC RESOURCE
*-------------------------------

decodeBASIC	lda	resourceLENGTH+2	; check length
	bne	decodeBASIC_1	; 12 means no code
	lda	resourceLENGTH
	cmp	#12+1
	bcs	decodeBASIC_1
	rts

decodeBASIC_1	lda	dpRESOURCE	; push pointer to resource data
	clc
	adc	#iRES_DATA
	sta	dpBASIC
	lda	dpRESOURCE+2
	adc	#0
	sta	dpBASIC+2

	lda	dpBASIC	; adresse de fin de la ressource
	clc
	adc	resourceLENGTH
	sta	dpBASICEND
	lda	dpBASIC+2
	adc	resourceLENGTH+2
	sta	dpBASICEND+2
	
	lda	dpBASIC	; now points to the tokenized code
	clc
	adc	#iRES_DATA_BASIC
	sta	dpBASIC
	lda	dpBASIC+2
	adc	#0
	sta	dpBASIC+2

	@LOG_P	#strRETURN
	@LOG_P	#strRETURN

*---------------

db_LOOP	jsr	readTOKEN
	php
	jsr	decodeTOKEN	; decode token and output data
	bcs	db_ERR	; error encountered, exit
	plp		; did we reach the end?
	bcc	db_LOOP	; no, loop
	rts		; yes, exit
db_ERR	plp		; exit with error
	rts

*---------------

readTOKEN	lda	[dpBASIC]	; read one byte from the BASIC code
	and	#$ff
	sta	theTOKEN

	inc	dpBASIC	; increment pointer
	bne	readTOKEN_1
	inc	dpBASIC+2

readTOKEN_1	lda	dpBASIC+2	; check end of code
	cmp	dpBASICEND+2
	bne	readTOKEN_2
	lda	dpBASIC
	cmp	dpBASICEND
	bne	readTOKEN_2
	
	lda	theTOKEN	; end of code reached
	sec
	rts
readTOKEN_2	lda	theTOKEN	; end of code NOT reached
	clc
	rts

*---------------
* Decode a token
* If the value is <128, it is a string, output until bit 7 is 1

decodeTOKEN	lda	theTOKEN	; is it a code token?
	cmp	#128
	bcs	dt_CODE	; yes

	jsr	outputSTRING	; output the string
	bcc	decodeTOKEN	; loop or exit
	rts

dt_CODE	jsr	findTOKEN	; find the token
	bcc	dt_CODE_1	; found it, continue
	rts		; not found, exit

dt_CODE_1	jsr	readTOKEN	; read next token
	bcc	decodeTOKEN	; loop
	jsr	findTOKEN	; decode the last token
	sec
	rts		; and exit

*---------------
* Output a string
* If the value is <128, it is a string, loop until bit 7 is 1

outputSTRING	@LOG_C	#theTOKEN	; output a char
	jsr	readTOKEN	; read next token
	cmp	#128	; is it still a character?
	bcc	outputSTRING	; yes
	clc		; and continue	
	rts

*---------------

tokenEOI	=	$fd	; token - end of instruction
tokenVAR	=	$ff	; token - variable A1..Z9

*---

findTOKEN	lda	theTOKEN	; is it the variable token?
	cmp	#tokenVAR
	bne	findTOKEN_1	; no

	jsr	readTOKEN	; get the variable index
	dec		; yes, take its string
	asl
	tax
	lda	variableTABLE,x
	sta	theVARIABLE
	
	ldx	#^theVARIABLE	; output it
	ldy	#theVARIABLE
	jsr	doLOG_C
	clc		; continue
	rts

findTOKEN_1	ldy	#tokenTABLE	; loop through the token table
]lp	lda	|$0000,y	; does it exist?
	and	#$ff
	bne	findTOKEN_2	; yes
	sec		; end of table, exit
	rts
findTOKEN_2	cmp	theTOKEN	; is it our token?
	beq	findTOKEN_3	; yes!

	iny		; pointer++
	phy		; save pointer
	lda	|$0000,y	; get string length
	and	#$ff
	inc		; add one for the token
	clc
	adc	1,s	; add to pointer
	sta	1,s
	ply		; make it our new Y
	bra	]lp	; loop

findTOKEN_3	iny		; output the token string
	ldx	#^tokenTABLE
	jsr	doLOG_P

	clc		; continue
	rts

*--- Data

theTOKEN	ds	2

*--- Token strings

@token	mac
	dfb	]1
	str	]2
	<<<

tokenTABLE
	@token	$80;'IF'
	@token	$81;'='
	@token	$82;'<'
	@token	$83;'>'
	@token	$84;'AND'
	@token	$85;'OR'
	@token	$87;'EXIT'0d
	@token	$88;'END'0d
	@token	$89;'MOVE'
	@token	$8A;'TO'
	@token	$8B;'PRINT'
	@token	$8C;'SOUND'
	@token	$8E;'LET'
	@token	$8F;'+'
	@token	$90;'-'
	@token	$91;'*'
	@token	$92;'/'
	@token	$93;'=='	; (exactly matches)
	@token	$94;'<<'	; (does not match exactly)
	@token	$95;'MENU'
	@token	$A0;'TEXT$'
	@token	$A1;'CLICK$'
	@token	$B0;'VISITS#'
	@token	$B1;'RANDOM#'	; (1..100)
	@token	$B2;'LOOP#'
	@token	$B3;'VICTORY#'
	@token	$B4;'BADCOPY#'	; (??)
	@token	$C0;'STORAGE@'
	@token	$C1;'SCENE@'
	@token	$C2;'PLAYER@'
	@token	$C3;'MONSTER@'
	@token	$C4;'RANDOMSCN@'
	@token	$C5;'RANDOMCHR@'
	@token	$C6;'RANDOMOBJ@'
	@token	$D0;'PHYS.STR.BAS'
	@token	$D1;'PHYS.HIT.BAS'
	@token	$D2;'PHYS.ARM.BAS'
	@token	$D3;'PHYS.ACC.BAS'
	@token	$D4;'SPIR.STR.BAS'
	@token	$D5;'SPIR.HIT.BAS'
	@token	$D6;'SPIR.ARM.BAS'
	@token	$D7;'SPIR.ACC.BAS'
	@token	$D8;'PHYS.SPE.BAS'
	@token	$E0;'PHYS.STR.CUR'
	@token	$E1;'PHYS.HIT.CUR'
	@token	$E2;'PHYS.ARM.CUR'
	@token	$E3;'PHYS.ACC.CUR'
	@token	$E4;'SPIR.STR.CUR'
	@token	$E5;'SPIR.HIT.CUR'
	@token	$E6;'SPIR.ARM.CUR'
	@token	$E7;'SPIR.ACC.CUR'
	@token	$E8;'PHYS.SPE.CUR'
	@token	$FD;''0d	; END OF INSTRUCTION
	@token	$FE;'THEN'0d
*	@token	$FF;'VAR'	; VAR A1 TO Z9: A1=01, B1=0A TO Z9=EA
	dfb	0	; end of data

variableTABLE	asc	'A1A2A3A4A5A6A7A8A9'
	asc	'B1B2B3B4B5B6B7B8B9'
	asc	'C1C2C3C4C5C6C7C8C9'
	asc	'D1D2D3D4D5D6D7D8D9'
	asc	'E1E2E3E4E5E6E7E8E9'
	asc	'F1F2F3F4F5F6F7F8F9'
	asc	'G1G2G3G4G5G6G7G8G9'
	asc	'H1H2H3H4H5H6H7H8H9'
	asc	'I1I2I3I4I5I6I7I8I9'
	asc	'J1J2J3J4J5J6J7J8J9'
	asc	'K1K2K3K4K5K6K7K8K9'
	asc	'L1L2L3L4L5L6L7L8L9'
	asc	'M1M2M3M4M5M6M7M8M9'
	asc	'N1N2N3N4N5N6N7N8N9'
	asc	'O1O2O3O4O5O6O7O8O9'
	asc	'P1P2P3P4P5P6P7P8P9'
	asc	'Q1Q2Q3Q4Q5Q6Q7Q8Q9'
	asc	'R1R2R3R4R5R6R7R8R9'
	asc	'S1S2S3S4S5S6S7S8S9'
	asc	'T1T2T3T4T5T6T7T8T9'
	asc	'U1U2U3U4U5U6U7U8U9'
	asc	'V1V2V3V4V5V6V7V8V9'
	asc	'W1W2W3W4W5W6W7W8W9'
	asc	'X1X2X3X4X5X6X7X8X9'
	asc	'Y1Y2Y3Y4Y5Y6Y7Y8Y9'
	asc	'Z1Z2Z3Z4Z5Z6Z7Z8Z9'

theVARIABLE	asc	'A1'00

*-------------------------------
* FIND RESOURCE TYPE
*-------------------------------
* Returns a pointer to the reference type list of a specific resource
* Eg. returns the pointer of the resource type CODE
* Source: Figure 1-15 of More Macintosh Toolbox
*
* In:
*  X/Y: pointer to 4-char resource type string (CODE)
* Out:
*  X/Y: pointer to the reference type list if found, or 0 if not found
*  Carry: clear if resource type found
*
*         set if resource type not found
*  dpTYPELIST points to resource type list item

findRESOURCETYPE
	sty	Debut	; resource string to search for
	stx	Debut+2

	lda	nbTYPES	; mon index
	sta	I

	lda	ptrTYPELIST	; set pointer to resource type list
	clc
	adc	#2
	sta	dpTYPELIST
	lda	ptrTYPELIST+2
	adc	#0
	sta	dpTYPELIST+2
	
]lp	ldy	#iRT_NAME	; useless but more readable
	lda	[Debut],y
	cmp	[dpTYPELIST],y
	bne	frt_next
	ldy	#2
	lda	[Debut],y
	cmp	[dpTYPELIST],y
	beq	frt_found	; name is found

frt_next	lda	dpTYPELIST	; next entry
	clc
	adc	#iRT_SIZE
	sta	dpTYPELIST
	lda	dpTYPELIST+2
	adc	#0
	sta	dpTYPELIST+2

	dec	I
	bne	]lp

	ldy	#0
	tyx
	sec
	rts

frt_found	ldy	dpTYPELIST
	ldx	dpTYPELIST+2
	clc
	rts

*-------------------------------
* GET RESOURCE TYPE COUNT
*-------------------------------
* Returns the number of resources of the current type + 1
* Eg. number of resources of type CODE
* Source: Figure 1-15 of More Macintosh Toolbox
*
* In:
* Out:
*  A: number of resource types

getRESOURCETYPECOUNT
	ldy	#iRT_COUNT
	lda	[dpTYPELIST],y
	xba
	inc
	clc
	rts

*-------------------------------
* GET RESOURCE REFERENCE LIST
*-------------------------------
* Returns a pointer to the reference list of the current type
* Eg. pointer to the list of references of resources of type CODE
* Source: Figure 1-16 of More Macintosh Toolbox
*
* In:
* Out:
*  X/Y: memory pointer to reference list for current type

getREFERENCELIST
	ldy	#iRT_OFFSET
	lda	[dpTYPELIST],y
	xba
	clc
	adc	ptrTYPELIST
	sta	dpREFERENCELIST
	tax
	lda	#0
	adc	ptrTYPELIST+2
	sta	dpREFERENCELIST+2
	tay
	clc
	rts

*------------------------------
* GET RESOURCE ENTRY POINTER
*------------------------------
* Returns a pointer to a resource entry
* Eg. pointer to resource entry of type CODE of ID = 1
* Source: Figure 1-16 of More Macintosh Toolbox
*
* In:
*  A: resource entry to get (1..N)
* Out:
*  X/Y: pointer to resource entry

getRESOURCEENTRYPOINTER
	cmp	#0
	bne	grep_1
	tay		; return 0
	tax
	sec
	rts

grep_1	tax		; calculate the offset
	lda	#0	; 0 => 0
]lp	dex		; 1 -> 12
	cpx	#0	; 2 -> 24
	beq	grep_2
	clc
	adc	#iRE_SIZE
	bra	]lp

grep_2	clc
	adc	dpREFERENCELIST
	sta	dpRESOURCEENTRY
	tay
	lda	#0
	adc	dpREFERENCELIST+2
	sta	dpRESOURCEENTRY+2
	tax
	clc
	rts

*------------------------------
* GET RESOURCE POINTER
*------------------------------
* Returns a pointer to a resource of specific type and ID
* Eg. returns the pointer to resource of type CODE and ID = 1
* Source: Figure 1.13 of More Macintosh Toolbox
*
* In:
* Out:
*  X/Y: pointer to resource

getRESOURCEPOINTER
	ldy	#iRE_OFFDATA+1	; 24-bit addressing
	lda	[dpRESOURCEENTRY],y
	xba
	clc
	adc	ptrDATA
	sta	dpRESOURCE
	tax		; save low pointer to X
	ldy	#iRE_OFFDATA
	lda	[dpRESOURCEENTRY],y
	and	#$ff
	adc	ptrDATA+2
	sta	dpRESOURCE+2

	txy		; transfert low pointer to Y
	tax		; and set high to X
	clc
	rts

*------------------------------
* GET RESOURCE NAME POINTER
*------------------------------
* Returns a pointer to a resource name of specific type and ID
* Eg. returns the pointer to resource name of type CODE and ID = 1
* Source: Figure 1.13 of More Macintosh Toolbox
*
* In:
* Out:
*  X/Y: pointer to resource

getRESOURCENAMEPOINTER
	ldy	#iRE_OFFNAME	; 16-bit addressing
	lda	[dpRESOURCEENTRY],y
	xba
	cmp	#$ffff
	beq	grnp_1
	clc
	adc	ptrNAMELIST
	sta	dpRESOURCENAME
	tay
	lda	#0
	adc	ptrNAMELIST+2
	sta	dpRESOURCENAME+2
	tax
	clc
	rts
grnp_1	ldy	#0
	tyx
	sec
	rts

*----------------------------------------
* Entry point for SAVE LOG
*----------------------------------------

newLOG	lda	wiLOG
	ora	wiLOG+2
	bne	newLOG1
	rts		; log window is not open

newLOG1	PushWord	#160
	PushWord	#40
	PushWord	#refIsResource
	PushLong	#saveSTR
	PushWord	#0
	PushLong	#sLOG
	PushLong	#replyPTR
	_SFPutFile2

	lda	replyPTR
	bne	newLOG2
	rts

newLOG2	jsr	saveLOG
	rts

*----------------------------------------
* Entry point for CONVERT
*----------------------------------------

newCONVERT
	rts

*----------------------------------------
* Convert patterns from Mac to IIgs
*----------------------------------------

convertPATTERNS
	lda	dpRESOURCE	; set pointer to PAT# data
	clc
	adc	#iRES_DATA
	sta	Debut
	lda	dpRESOURCE+2
	adc	#0
	sta	Debut+2
	
	lda	[Debut]	; get the number of patterns
	xba
	sta	patternCOUNT
	
	lda	Debut	; point to pattern data
	clc
	adc	#2
	sta	Debut
	lda	Debut+2
	adc	#0
	sta	Debut+2

	lda	ptrBUFFER	; buffer d'arrivŽe
	sta	Arrivee
	lda	ptrBUFFER+2
	sta	Arrivee+2
	
*--- Convertit tous les motifs

	lda	#1
	sta	K

]lp	jsr	convertPATTERN	; convert one pattern
	
	inc	K	; next pattern
	lda	K
	cmp	patternCOUNT
	bcc	]lp
	beq	]lp

*--- Now, save the resource

*	lda	patternCOUNT
*	asl
*	asl
*	asl
*	asl
*	asl
	
	pha		; define the handle size
	pha
	PushWord	patternCOUNT
	PushWord	#32
	_Multiply		; see above ;-)
	ply
	sty	resourceLENGTH
	plx
	stx	resourceLENGTH+2
	jsr	resHANDLE	; create the handle

	PushLong	ptrBUFFER	; copy data to resource handle
	PushLong	haRESOURCE
	PushLong	resourceLENGTH
	_PtrToHand
	
	jsr	saveRESOURCE	; save the resource
	rts		; and return (JMP would have been cool, too)
	
*---------------

convertPATTERN	ldy	#0	; get input
]lp	lda	[Debut],y
	sta	patternMAC,y
	iny
	iny
	cpy	#8
	bcc	]lp

	ldx	#0	; clear output
]lp	stz	patternIIGS,x
	inx
	inx
	cpx	#32
	bcc	]lp

	ldx	#0	; source index 0..7
	txy		; destination index 0..31
	sep	#$30
]lp	jsr	convertBYTE
	inx
	cpx	#8
	bcc	]lp

	rep	#$30	; save IIgs pattern
	ldy	#0
]lp	lda	patternIIGS,y
	sta	[Arrivee],y
	iny
	iny
	cpy	#32
	bcc	]lp

	lda	Debut	; next source address
	clc
	adc	#8
	sta	Debut
	lda	Debut+2
	adc	#0
	sta	Debut+2
	
	lda	Arrivee	; next destination address
	clc
	adc	#32
	sta	Arrivee
	lda	Arrivee+2
	adc	#0
	sta	Arrivee+2
	rts

*---

	mx	%11

convertBYTE	lda	patternMAC,x
	and	#%10000000
	beq	cb_7
	lda	#$F0
	sta	patternIIGS,y
cb_7	lda	patternMAC,x
	and	#%01000000
	beq	cb_6
	lda	patternIIGS,y
	ora	#$0F
	sta	patternIIGS,y
cb_6	iny
	lda	patternMAC,x
	and	#%00100000
	beq	cb_5
	lda	#$F0
	sta	patternIIGS,y
cb_5	lda	patternMAC,x
	and	#%00010000
	beq	cb_4
	lda	patternIIGS,y
	ora	#$0F
	sta	patternIIGS,y
cb_4	iny
	lda	patternMAC,x
	and	#%00001000
	beq	cb_3
	lda	#$F0
	sta	patternIIGS,y
cb_3	lda	patternMAC,x
	and	#%00000100
	beq	cb_2
	lda	patternIIGS,y
	ora	#$0F
	sta	patternIIGS,y
cb_2	iny
	lda	patternMAC,x
	and	#%00000010
	beq	cb_1
	lda	#$F0
	sta	patternIIGS,y
cb_1	lda	patternMAC,x
	and	#%00000001
	beq	cb_0
	lda	patternIIGS,y
	ora	#$0F
	sta	patternIIGS,y
cb_0	iny
	rts
	
	mx	%00
	
*--- Data

patternCOUNT	ds	2	; number of MAC patterns
patternMAC	ds	8
patternIIGS	ds	32

*----------------------------------------
* MEMORY DATA
*----------------------------------------

ptrDATA	ds	4	; pointer to resource data
ptrMAP	ds	4	; pointer to resource map
ptrTYPELIST	ds	4	; pointer to resource type list
ptrNAMELIST	ds	4	; pointer to resource name list
ptrEOF	ds	4	; pointer to end of file

nbTYPES	ds	2	; number of resource types
nbTYPES_SAVE	ds	2	; backup value

*----------------------------------------
* GS/OS DATA
*----------------------------------------

sLOG	strl	'Logfile'	; default logfile name
sAPPLICATION	strl	'Application'	; default application name

macOPEN	dw	15	; pcount
	ds	2	; ref_num
	adrl	macpathPTR1	; pathname
	ds	2	; request_access
	dw	1	; resource_num ***
	ds	2	; access
	ds	2	; file_type
	ds	4	; aux_type
	ds	2	; storage_type
	ds	8	; create_td
	ds	8	; modify_td
	ds	4	; option_list
	ds	4	; eof
	ds	4	; blocks_used
macEOF	ds	4	; resource_eof
	ds	4	; resource_blocks

macREAD	dw	5	; +0  pcount
	ds	2	; +2  ref_num
	ds	4	; +4  data_buffer
	ds	4	; +8  request_count
	ds	4	; +12 transfer_count
	dw	1	; +16 cache_priority

macCLOSE	dw	1	; +0  pcount
	ds	2	; +2  ref_num

*----------------------------------------
* RESOURCE DATA
*----------------------------------------

strACHR	asc	'ACHR'	; Character		$BD01
strACOD	asc	'ACOD'	; Code		$BD02
strAOBJ	asc	'AOBJ'	; Object		$BD03
strASCN	asc	'ASCN'	; Scene		$BD04
strASND	asc	'ASND'	; Sound		$BD05
strATXT	asc	'ATXT'	; Text		$BD06
strGCOD	asc	'GCOD'	; Global code		$BD07
strPATT	asc	'PAT#'	; Pattern (to rewrite)	$802F rPatternList (from 8 bytes to 32 bytes)
strVERS	asc	'VERS'	; Game version		$BD08

resourceTYPE	ds	2	; requested IIgs resource type
resourceID	ds	4	; where we temporary store the resource ID
resourceLENGTH	ds	4	; length of resource
fileID	ds	2	; ID of open resource file

haBD01	ds	4	; my handles of rResNames
haBD02	ds	4
haBD03	ds	4
haBD04	ds	4
haBD05	ds	4
haBD06	ds	4
haBD07	ds	4
haBD08	ds	4

*----------------------------------------
* TEXT DATA
*----------------------------------------

strOPENING	asc	0d0d'Opening '00	; heading CR b/c we append data
errMACOPEN	asc	0d'ERR>>> Error while opening file.'00
errMACREAD	asc	0d'ERR>>> Error while reading file.'00
errMACCLOSE	asc	0d'ERR>>> Error while closing file.'00
errNORESFORK	asc	0d'ERR>>> No resource fork found.'00
errNOMACFORK	asc	0d'ERR>>> Not a Macintosh resource file.'00
errMEMORY	asc	0d'ERR>>> Memory error.'00
strDONE	asc	0d0d'SUCCESS>>> Done!'00

errRESFILE	asc	0d'ERR>>> Cannot create resource file'00
errOPENRESFILE	asc	0d'ERR>>> Cannot open resource file'00

strNBTYPES	asc	0d'Number of types in the map: $'00
strHTYPELIST	asc	0d0d'Resource type list'
	asc	0d'Type Cnt  Offset'00
strHNAMELIST	asc	0d0d'Resource name list'00

strNORESFOUND	asc	0d'ERR>>> No resources found.'00
strRESNAME	asc	0d0d'Creating rResName resources'00

strREFHEADER	asc	0d0d'List of resources of type '00
strREFCOUNT	asc	0d'Number of resources: $'00
strREFLIST	asc	0d'ID     RAM Ptr    Length    Name'00
	
*----------------------------------------
* ANALYZE FILE
*----------------------------------------

*----------------------------------------
* Entry point for FILE COPY
*----------------------------------------

meBATCH         jsr       batchPFXIN           ; first window
                jsr       batchWINDOW0
                cpy       #batCANC0
                beq       meBATCH1

meBATCH0        jsr       batchWINDOW2         ; second window
                cpy       #batBACK2
                beq       meBATCH
                cpy       #batNEXT2
                beq       meBATCH2

meBATCH1        rts                            ; we cancel

meBATCH2        =         *                    ; we continue
                jsr       batchPFXOUT
                jsr       checkPFXOUT
                bcs       meBATCH0             ; destination prefix is wrong

* V1.0b4
                PushLong  #0
                _RefreshDesktop
*

                jsr       GSOSsetPFXsave
                jsr       doFC                 ; do file copy!
                cmp       #-1                  ; destination path in source path?
                bne       meBATCH3

                PushWord  #0                   ; Bad prefix
                PushWord  #5                   ; flags
                PushLong  #0
                PushLong  #alertSAME           ; reference of alert
                _AlertWindow
                pla
                bra       meBATCH0

meBATCH3        rts

*----------------------------------------
* Entry point for DISK COPY
*----------------------------------------

dcBATCH         jsr       batchPFXIN           ; first window
                jsr       batchWINDOW0
                cpy       #batCANC0
                beq       dcBATCH1

dcBATCHa        jsr       batchDISK            ; second window
                cpy       #dcBACK
                beq       dcBATCH
                cpy       #dcCANC
                beq       dcBATCH1

dcBATCH0        jsr       batchWINDOW2         ; third window
                cpy       #batBACK2
                beq       dcBATCHa
                cpy       #batNEXT2
                beq       dcBATCH2

dcBATCH1        rts                            ; we cancel

dcBATCH2        =         *                    ; we continue
                jsr       batchPFXOUT
                jsr       checkPFXOUT
                bcs       dcBATCH0             ; destination prefix is wrong

* V1.0b4
                PushLong  #0
                _RefreshDesktop
*
                rts

                jsr       GSOSsetPFXsave
* jsr doBC ; do block copy!
                cmp       #-1                  ; destination path in source path?
                bne       dcBATCH3

                PushWord  #0                   ; Bad prefix
                PushWord  #5                   ; flags
                PushLong  #0
                PushLong  #alertSAME           ; reference of alert
                _AlertWindow
                pla
                bra       dcBATCH0

dcBATCH3        rts


*----------------------------------------
* First modal window: device
*----------------------------------------

batchWINDOW0    =         *
                pha
                pha
                PushLong  #0
                PushLong  #1
                PushLong  #PAINTBATCH0
                PushLong  #0
                PushWord  #refIsResource
                PushLong  #wBATCH0
                PushWord  #$800e
                _NewWindow2
                PullLong  wiBATCH0

* v1.0b8
baWINDOW2       lda       #deviceALL           ; all devices
                jsr       buildPOPUP

]lp             pha
                pha
                PushLong  #taskREC
                PushLong  #0
                PushLong  #0
                PushLong  #-1
                PushWord  #%11000000_00011000
                _DoModalWindow
                ply
                sty       batchBUTTON
                plx
                cpy       #batBACK0            ; Easter egg
                beq       batchWINDOW07
                cpy       #batNEXT0            ; end
                beq       batchWINDOW08
                cpy       #batCANC0            ; cancel
                beq       batchWINDOW09

                cpy       #batREFR0            ; v1.0b8
                beq       baWINDOW2
* bne baWINDOW4
*
* jsr popupUPDATE
* bra baWINDOW2

baWINDOW4       cpy       #batPOPUP
                bne       ]lp                  ; blahblah
                jsr       doPOPUP
                bra       ]lp

*blahblah cpy #batREFR0 ; refresh list
* beq baWINDOW2
* bne ]lp
* jsr popupUPDATE
* bra ]lp

batchWINDOW07   jsr       batchEASTER
                bra       ]lp

batchWINDOW08   =         *
                jsr       batchESCAPE0
                bcs       ]lp

batchWINDOW09   =         *
                _InitCursor
                PushLong  wiBATCH0
                _CloseWindow

* PushWord #batPOPUP
* _DeleteMenu

                ldy       batchBUTTON
                rts

batchBUTTON     ds        2

*----------------------------------------
* First modal window:
*----------------------------------------

batchWINDOW1    pha
                pha
                PushLong  #0
                PushLong  #1
                PushLong  #PAINTBATCH1
                PushLong  #0
                PushWord  #refIsResource
                PushLong  #wBATCH1
                PushWord  #$800e
                _NewWindow2
                PullLong  wiBATCH1

batchWINDOW12   jsr       batchENTRY1

]lp             pha
                pha
                PushLong  #taskREC
                PushLong  #0
                PushLong  #0
                PushLong  #-1
                PushWord  #%11000000_00011000
                _DoModalWindow
                ply
                sty       batchBUTTON
                plx
                cpy       #batBACK1
                beq       batchWINDOW17
                cpy       #batNEXT1
                beq       batchWINDOW18
                cpy       #batCANC1
                beq       batchWINDOW19
                cpy       #batBROW1
                bne       ]lp

                jsr       stdOPEN4
                bcs       batchWINDOW16        ; v1.0b7
                jsr       batchPFXIN
batchWINDOW16   bra       batchWINDOW12

batchWINDOW17   jsr       batchEASTER
                bra       ]lp

batchWINDOW18   phy
                jsr       batchESCAPE1
                ply

batchWINDOW19   phy
                _InitCursor
                PushLong  wiBATCH1
                _CloseWindow
                ply
                rts

*----------------------------------------
* Disk copy: modal window
*----------------------------------------

batchDISK       pha
                pha
                PushLong  #0
                PushLong  #1
                PushLong  #PAINTDISK
                PushLong  #0
                PushWord  #refIsResource
                PushLong  #wDISK
                PushWord  #$800e
                _NewWindow2
                PullLong  wiDISK

batchDISK12     =         *                    ; jsr diskENTRY1

]lp             pha
                pha
                PushLong  #taskREC
                PushLong  #0
                PushLong  #0
                PushLong  #-1
                PushWord  #%11000000_00011000
                _DoModalWindow
                ply
                sty       batchBUTTON
                plx
                cpy       #dcBACK
                beq       batchDISK19
                cpy       #dcNEXT
                beq       batchDISK19
                cpy       #dcCANC
                beq       batchDISK19
                cpy       #dcTEST
                bne       ]lp

                jsr       doBATCH
                bra       batchDISK12

batchDISK19     phy
                _InitCursor
                PushLong  wiDISK
                _CloseWindow
                ply
                rts


*----------------------------------------
* Second modal window: destination folder
*----------------------------------------

batchWINDOW2    pha
                pha
                PushLong  #0
                PushLong  #1
                PushLong  #PAINTBATCH2
                PushLong  #0
                PushWord  #refIsResource
                PushLong  #wBATCH2
                PushWord  #$800e
                _NewWindow2
                PullLong  wiBATCH2

batchWINDOW22   jsr       batchENTRY2

]lp             pha
                pha
                PushLong  #taskREC
                PushLong  #0
                PushLong  #0
                PushLong  #-1
                PushWord  #%11000000_00011000
                _DoModalWindow
                ply
                sty       batchBUTTON
                plx
                cpy       #batNEXT2
                beq       batchWINDOW28
                cpy       #batCANC2
                beq       batchWINDOW29
                cpy       #batBACK2
                beq       batchWINDOW29
                cpy       #batBROW2
                bne       ]lp

                jsr       stdSAVE2
* bcs batchWINDOW27 ; v1.0b7
                jsr       batchPFXIN
batchWINDOW27   bra       batchWINDOW22

batchWINDOW28   phy
                jsr       batchESCAPE2
                ply

batchWINDOW29   phy
                _InitCursor
                PushLong  wiBATCH2
                _CloseWindow
                ply
                rts

*--------------

PAINTBATCH0     PushLong  wiBATCH0
                _DrawControls
                rtl

PAINTBATCH1     PushLong  wiBATCH1
                _DrawControls
                rtl

PAINTBATCH2     PushLong  wiBATCH2
                _DrawControls
                rtl

PAINTDISK       PushLong  wiDISK
                _DrawControls
                rtl

*--------------

wiBATCH0        ds        4
wiBATCH1        ds        4
wiBATCH2        ds        4
wiDISK          ds        4

*--------------

doBATCH         sep       #$20
                ldal      $c034
                inc
                stal      $c034
                rep       #$20
                rts

*--------------

batchESCAPE0    =         *
                lda       thePOPUP
                cmp       #welcomeITEM
                bne       batchESC01

                pha                            ; no device selected
                PushWord  #4                   ; same player, shoot again
                PushLong  #0
                PushLong  #alertDEVICE
                _AlertWindow
                pla
                sec
                rts

batchESC01      jsr       getPOPUP

* PushLong popctlHA
* _HLock

* copy the device name until a '(' is found

                sep       #$20
                ldy       #1
]lp             lda       [popctlPTR],y
                cmp       #' '
                beq       batchESC02
                sta       menuNAME2,y
                iny
                cpy       #126                 ; maxLength
                bcc       ]lp

                sec                            ; for further error handling
                rts

batchESC02      dey                            ; length found
                sty       menuNAME

                rep       #$20

* now loop through the devices
* to find the right device

* stz theDEVICE

                lda       #1                   ; start with device 1
                sta       proDIopen+2

]lp             jsl       proDOS               ; get device info
                dw        $202C
                adrl      proDIopen
                bcc       batchESC04
                cmp       #$0011               ; no more devices
                beq       batchESC09

batchESC03      inc       proDIopen+2
                bra       ]lp

batchESC04      ldy       devNAMEopen          ; compare length
                cpy       menuNAME
                bne       batchESC03

]lp             lda       devNAMEopen,y
                cmp       menuNAME,y
                bne       batchESC03
                dey
                bne       ]lp

batchESC09      clc
                rts

* lda proDIopen+2
* sta theDEVICE

* this is the end, we have it or not

*batchESC09 PushLong popctlHA
* _HUnlock
* PushLong popctlHA
* _DisposeHandle
* rts

*--------------

batchENTRY1     PushLong  wiBATCH1
                PushLong  #batPATH1
                PushLong  #batVPATH1
                _SetLETextByID
                rts

batchESCAPE1    PushLong  wiBATCH1
                PushLong  #batPATH1
                PushLong  #batVPATH1
                _GetLETextByID
                rts

batchEASTER     PushLong  wiBATCH1
                PushLong  #batPATH1
                PushLong  #batEASTER
                _SetLETextByID
                rts

*--------------

batchENTRY2     PushLong  wiBATCH2
                PushLong  #batPATH2
                PushLong  #batVPATH2
                _SetLETextByID
                rts

batchESCAPE2    PushLong  wiBATCH2
                PushLong  #batPATH2
                PushLong  #batVPATH2
                _GetLETextByID
                rts

*--------------

batchPFXIN      lda       pfxOPEN2             ; copy length
                sta       batVPATH1
                lda       pfxSAVE2
                sta       batVPATH2

                ldx       #256-2               ; copy string
]lp             lda       pfxOPEN3,x
                sta       batVPATH1+1,x
                lda       pfxSAVE3,x
                sta       batVPATH2+1,x
                dex
                dex
                bpl       ]lp
                rts

batchPFXOUT     lda       batVPATH1            ; copy length
                and       #$00ff
                sta       pfxOPEN2
                lda       batVPATH2
                and       #$00ff
                sta       pfxSAVE2

                ldx       #256-2               ; copy string
]lp             lda       batVPATH1+1,x
                sta       pfxOPEN3,x
                lda       batVPATH2+1,x
                sta       pfxSAVE3,x
                dex
                dex
                bpl       ]lp

                rts

*--------------

checkPFXOUT     =         *
                lda       pfxSAVE2             ; length is null
                beq       checkPFXOUTerr
                cmp       #1                   ; length is only one char
                beq       checkPFXOUTerr

                sep       #$20                 ; it does not begin with :
                lda       pfxSAVE3
                cmp       #':'
                bne       checkPFXOUTerr

                rep       #$20

                jsr       GSOScheckPFXsave
                bcs       checkPFXOUTerr

                clc
                rts

checkPFXOUTerr  =         *
                rep       #$20

                PushWord  #0                   ; Bad prefix
                PushWord  #5                   ; flags
                PushLong  #0
                PushLong  #alertPATH           ; reference of alert
                _AlertWindow
                pla
                sec
                rts

*--------------

batVPATH0       ds        262
batVPATH1       ds        262
batVPATH2       ds        262

*--------------

batEASTER       str       'Antoine says : Great! You have found the hidden message'

