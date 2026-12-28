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

*----------------------------------------
* Entry point for OPEN FILE
*----------------------------------------

newOPEN	PushWord	#120
	PushWord	#43
	PushWord	#refIsResource
	PushLong	#loadSTR
	PushLong	#0
	PushLong	#0	; fileLIST
	PushLong	#replyPTR
	_SFGetFile2
	
	lda	replyPTR
	bne	newOPEN1
	rts

newOPEN1	jsr	meLOG
	jsr	analyzeFILE
	rts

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

	ldx	ptrADDRESS+2	; set data buffer
	ldy	ptrADDRESS
	sty	macREAD+4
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

*--- Set pointers to resource data and resource map

af_6	ldy	#2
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

	lda	[dpTYPELIST]
	xba
	inc
	sta	nbTYPES
	sta	nbTYPES_SAVE
	jsr	hexIT

	@LOG_C	#strNBTYPES
	@LOG_C	#strHEX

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
	@LOG_C	#strHEX

	@LOG_P	#strSPACE	; print offset from beginning of resource type
	ldy	#iRT_OFFSET	; list to reference list for this type
	lda	[dpTYPELIST],y
	xba
	jsr	hexIT
	@LOG_C	#strHEX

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
	
*--- The end!

	@LOG_C	#strDONE
	rts

*----------------------------------------
* Misc routines
*----------------------------------------

hexIT	pha
	pha
	pha
	_HexIt
	pla
	sta	strHEX
	pla
	sta	strHEX+2
	rts

*---

strHEX	ds	5	; 4 + trailing 0

*-------------------------------
* FIND RESOURCE TYPE
*-------------------------------
* In:
*  X/Y: pointer to resource type string
* Out:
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

	sec
	rts

frt_found	clc
	rts

*-------------------------------
* GET RESOURCE TYPE COUNT
*-------------------------------
* In:
* Out:
*  A: number of resource types

getRESOURCETYPECOUNT
	ldy	#iRT_COUNT
	lda	[dpTYPELIST],y
	xba
	inc
	rts

*-------------------------------
* GET RESOURCE TYPE REFERENCE LIST
*-------------------------------
* In:
* Out:
*  X/Y: pointer to reference list for current type

getRESOURCETYPEREFERENCELIST
	ldy	#iRT_OFFSET
	lda	[dpTYPELIST],y
	xba
	clc
	adc	ptrTYPELIST
	tax
	lda	#0
	adc	ptrTYPELIST+2
	tay
	rts

*------------------------------
* GET RESOURCE ENTRY POINTER
*------------------------------
* In:
*  A: resource entry to get (1..N)
* Out:
*  X/Y: pointer to resource entry

getRESOURCEENTRYPOINTER
	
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

sLOG	strl	'Logfile.txt'

macOPEN	dw	15	; pcount
	ds	2	; ref_num
	adrl	pathPTR1	; pathname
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
* TEXT DATA
*----------------------------------------

strOPENING	asc	'Opening '00
errMACOPEN	asc	0d'ERR>>> Error while opening file.'00
errMACREAD	asc	0d'ERR>>> Error while reading file.'00
errMACCLOSE	asc	0d'ERR>>> Error while closing file.'00
errNORESFORK	asc	0d'ERR>>> No resource fork found.'00
errNOMACFORK	asc	0d'ERR>>> Not a Macintosh resource file.'00
errMEMORY	asc	0d'ERR>>> Memory error.'00
strDONE	asc	0d0d'SUCCESS>>> Done!'00

strNBTYPES	asc	0d'Number of types in the map (+1) : $'00
strHTYPELIST	asc	0d0d'Resource type list'
	asc	0d'Type Cnt  Offset'00
strHNAMELIST	asc	0d0d'Resource name list'00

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

