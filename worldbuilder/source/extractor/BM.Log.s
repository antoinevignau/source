*----------------------------------------
* BatchMan : Log
*----------------------------------------

tePASCAL	=	0
teC	=	1
teC1	=	2
teUNFORMAT	=	5

*--------------

meLOG        lda       optVDOLOG            ; we don't log info
             bne       meLOG0
             rts

meLOG0       lda       wiLOG
             ora       wiLOG+2
             beq       meLOG1

             PushLong  wiLOG
             _SelectWindow
             bra       meLOG2

meLOG1       pha
             pha
             PushLong  #0
             PushLong  #wLOG
             PushLong  #PAINTLOG
             PushLong  #0
             PushWord  #refIsResource
             PushLong  #wLOG
             PushWord  #$800e
             _NewWindow2
             PullLong  wiLOG

             PushLong  wiLOG
             _ShowWindow

meLOG2       PushLong  #0	; now clear selection
             PushLong  #-1	; after the Welcome message
             PushLong  #0
             _TESetSelection

             PushLong  #0
             _TEClear
             rts

*--------------

saveLOG	PushLong	wiLOG
	_SelectWindow

	jsr	getLOG

* set pointer to TE text

	PushLong	haLOG
	phd
	tsc
	tcd
	lda	[3]
	sta	logWRITE+4
	ldy	#2
	lda	[3],y
	sta	logWRITE+6
	pld
	pla
	pla

* set length of logfile

	PushLong	#0
	PushLong	haLOG
	_GetHandleSize
	pla
	sta	logCREATE+16
	sta	logWRITE+8
	pla
	sta	logCREATE+18
	sta	logWRITE+10
	
*--- Move to end of file if log exists

	jsl	GSOS	; ** new **
	dw	$2002
	adrl	logDELETE
	
	jsl	GSOS
	dw	$2001
	adrl	logCREATE
	
	jsl	GSOS
	dw	$2010
	adrl	logOPEN
	
	lda	logOPEN+2
*	sta	logSETMARK+2
	sta	logWRITE+2
	sta	logCLOSE+2

*--- Move to the end of file if necessary
*
*	lda	logOPENeof
*	sta	logSETMARK+6
*	lda	logOPENeof+2
*	sta	logSETMARK+8
*	
*	jsl	GSOS
*	dw	$2016
*	adrl	logSETMARK
	
	jsl	GSOS
	dw	$2013
	adrl	logWRITE
	
	jsl	GSOS
	dw	$2014
	adrl	logCLOSE
	rts

*---

logCREATE    dw        6                    ; 00
             adrl      pathPTR1             ; 02 pathname
             dw        $c3                  ; 06 access
             dw        $04                  ; 08 fileType
             ds        4                    ; 0A auxType
             dw        $01                  ; 0E storageType
             ds        4                    ; 10 eof

logDELETE	dw	1	; 00 pcount
	adrl	pathPTR1	; 02 pathname

logOPEN      dw        12                   ; 00
             ds        2                    ; 02 refNum
             adrl      pathPTR1             ; 04 pathname
             dw        2                    ; 08 write
             dw        0                    ; 0A data fork
             ds        2                    ; 0C access
             ds        2                    ; 0E fileType
             ds        4                    ; 10 auxType
             ds        2                    ; 14 storageType
             ds        8                    ; 16 createTime
             ds        8                    ;    modifyTime
             ds        4                    ;    optionList
logOPENeof   ds        4                    ;    eof

logSETMARK   dw        3                    ; 00
             ds        2                    ; refNum
             dw        0                    ; base
             ds        4                    ; displacement

logWRITE     dw        4                    ; 00
             ds        2                    ; 02 refNum
             ds        4                    ; 04 dataBuffer
             ds        4                    ; 08 requestCount
             ds        4                    ; 0C transferCount

logCLOSE     dw        1                    ; 00
             ds        2                    ; 02 refNum

*--------------

getLOG	PushLong	#0
	PushWord	#%00000000_00011101	; pointer to handle + unformatted
	PushLong	#haLOG		; the # is normal, see above
	PushLong	#0		; or read page 704 of Toolbox Volume 3
	PushWord	#3
	PushLong	#0
	PushLong	#0
	_TEGetText
	PullLong	lenLOG
	
	PushLong	haLOG
	_HLock
	rts

*--------------

disposeLOG	lda	haLOG
	ora	haLOG+2
	beq	disposeLOG1

	PushLong	haLOG
	_HUnlock
	PushLong	haLOG
	_DisposeHandle
disposeLOG1	rts

*--------------

closeLOG	lda	wiLOG
	ora	wiLOG+2
	beq	closeLOG1

	PushLong	wiLOG
	_CloseWindow
closeLOG1	rts

*--------------

doLOG_P	lda	#tePASCAL
	bra	doLOG
doLOG_C	lda	#teC
	bra	doLOG
doLOG_C1	lda	#teC1

doLOG	pha		; word - textDescriptor
	phx		; long - textRef
	phy

	PushLong	#-1	; selectionStart
	PushLong	#-1	; selectionEnd
	PushLong	#0	; teH
	_TESetSelection
	
	lda	#0
	pha		; long - textLength
	pha
	pha		; word - styleDescriptor
	pha		; long - styleRef
	pha
	pha		; long - teH
	pha
	_TEInsert
	rts

*---

doLOG_UNF	PushWord	#teUNFORMAT	; word - textDescriptor
	phx		; long - textRef
	phy

	PushLong	#-1	; selectionStart
	PushLong	#-1	; selectionEnd
	PushLong	#0	; teH
	_TESetSelection
	
	PushLong	#4	; textLength
	PushWord	#0	; styleDescriptor
	PushLong	#0	; styleRef
	PushLong	#0	; teH
	_TEInsert
	rts

*--------------

PAINTLOG     PushLong  wiLOG
             _DrawControls
             rtl

*--------------

wiLOG        ds        4

haLOG        ds        4
lenLOG       ds        4

*--------------

strSEP       str       ':'
strTAB       str       09
strCR        str       0d
strRETURN    str       0d
strSPC       str       ' '
strSPACE     str       ' '
strCOMMA     str       ','
strQUOTE	str	27
strBRACKET1	str	7b
strBRACKET2	str	7d

strSPROCESS  str       'Process started on '
strNBFILE    str       ' files copied - '
strUCANCEL   str       'Cancelled by User'
strBCANCEL   str       'Cancelled by Fishhead'
strSUCCESS   str       'Success'
strCONCERN   str       'With concerns'

*strOK str '[OK]'
*strKO str '[KO]'

* Just the GS/OS error
strPROerr    asc       '$00'
             ds        2                    ; end if with 0

* Just to get time
strTIME      ds        20                   ; a 20-byte buffer
             ds        2                    ; end it with 0

