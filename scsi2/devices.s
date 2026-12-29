*
* Devices
* Show all connected devices
*
* (c) 2023, Brutal Deluxe Software
* Visit brutaldeluxe.fr
*

	mx        %00
                rel
                lst       off            

*----------

                use       4/Int.Macs     
                use       4/Locator.Macs 
                use       4/Mem.Macs     
                use       4/Misc.Macs    
                use       4/Text.Macs    
                use       4/Util.Macs    

Debut           =         $00            
GSOS            =         $e100a8        

*---------- From MountIt

mountImage	=	$bd01
unmountImage	=	$bd02

noChange	=	$0000	; use disk image file parms
readOnly	=	$0001	; force read-only mode
readWrite	=	$0002	; force read-write if possible
noUpdate	=	$0001	; don't update image for unmountImage

*----------

dcREMOVE        =         $0004          
dcONLINE        =         $0010          
dcBLOCKDEVICE   =         $0080          

*----------

                phk                      
                plb                      

                tdc                      
                sta       myDP           

                _TLStartUp                 
                pha                      
                _MMStartUp                 
                pla                      
                sta       appID          
                ora       #$0100         
                sta       myID           

                _MTStartUp                 
                _TextStartUp                 
                _IMStartUp                 

                pha                      
                pha                      
                PushLong  #$010000       
                PushWord  myID           
                PushWord  #%11000000_00011100
                PushLong  #0             
                _NewHandle                 
                phd                      
                tsc                      
                tcd                      
                lda       [3]            
                sta       ptrBUFFER      
                ldy       #2             
                lda       [3],y          
                sta       ptrBUFFER+2    
                pld                      
                ply                      
                sty       haBUFFER       
                plx                      
                stx       haBUFFER+2     

*----------

                PushWord  #$00FF         
                PushWord  #$0080         
                _SetInGlobals                 
                PushWord  #$00FF         
                PushWord  #$0080         
                _SetOutGlobals                 
                PushWord  #$00FF         
                PushWord  #$0080         
                _SetErrGlobals                 

                PushWord  #0             
                PushLong  #3             
                _SetInputDevice                 
                PushWord  #0             
                PushLong  #3             
                _SetOutputDevice                 
                PushWord  #0             
                PushLong  #3             
                _SetErrorDevice                 

                PushWord  #0             
                _InitTextDev                 
                PushWord  #1             
                _InitTextDev                 
                PushWord  #2             
                _InitTextDev                 

                PushWord  #$0c           ; home
                _WriteChar                 

*----------------------------
* MAIN MENU
*----------------------------

mainMENU        PushLong  #strMAINMENU   
                _WriteCString                 

	jsr	waitFORKEY
	cmp	#"Q"
	beq	doQUIT
	cmp	#"q"
	beq	doQUIT
	cmp	#"1"
	bne	mainMENU_1
	brl	setALL
mainMENU_1	cmp	#"2"
	bne	mainMENU_2
	brl	setBLOCK
mainMENU_2	cmp	#"3"
	bne	mainMENU_3
	brl	doMOUNT
mainMENU_3	cmp	#"4"
	bne	mainMENU_4
	brl	doUNMOUNT
mainMENU_4	cmp	#"5"
	bne	mainMENU_5
	brl	doMOUNT_WRONG
mainMENU_5	cmp	#"6"
	bne	mainMENU
	brl	doUNMOUNT_WRONG

*----------------------------
* QUIT PROGRAM
*----------------------------

doQUIT          _IMShutDown                 
                _TextShutDown                 
                _MTShutDown                 

                PushWord  myID           
                _DisposeAll                 

                PushWord  appID          
                _MMShutDown                 

                _TLShutDown                 

                jsl       GSOS      
                dw        $2029          
                adrl      proQUIT        

                brk       $bd            

*----------------------------
* HANDLE MENU
*----------------------------

setALL	lda	#$ffff
	bne	showALL
setBLOCK	lda	#dcBLOCKDEVICE

showALL	sta	devMASK
	jsr	pollDEVICES
	jsr	waitFORKEY
	jmp	mainMENU

*-------------------------------
* MOUNT/UNMOUNT OK
*-------------------------------

doUNMOUNT_WRONG	PushWord	#unmountImage
	PushWord	#$8001
	PushLong	#myBRUTAL
	PushLong	#dataInUnmount2
	PushLong	#dataOutUnmount
	_SendRequest
	bra	doUNMOUNT_1

doUNMOUNT	PushWord	#unmountImage
	PushWord	#$8001
	PushLong	#myBRUTAL
	PushLong	#dataInUnmount
	PushLong	#dataOutUnmount
	_SendRequest

doUNMOUNT_1	lda	dataOutUnmount
                pha                      ; from a word to a string
                pha                      
                pha                      
                _HexIt                   
                PullLong	strRECVCOUNT

                lda	dataOutUnmount+2
                pha                      ; from a word to a string
                pha                      
                pha                      
                _HexIt                   
                PullLong	strRESULT

                PushLong	#strDATAOUT
                _WriteCString                 
	jmp	mainMENU

*---

doMOUNT_WRONG	PushWord	#mountImage
	PushWord	#$8001
	PushLong	#myBRUTAL
	PushLong	#dataInMount2
	PushLong	#dataOutMount
	_SendRequest
	bra	doMOUNT_1
	
doMOUNT	PushWord	#mountImage
	PushWord	#$8001
	PushLong	#myBRUTAL
	PushLong	#dataInMount
	PushLong	#dataOutMount
	_SendRequest

doMOUNT_1	lda	dataOutMount
                pha                      ; from a word to a string
                pha                      
                pha                      
                _HexIt                   
                PullLong	strRECVCOUNT2

                lda	dataOutMount+2
                pha                      ; from a word to a string
                pha                      
                pha                      
                _HexIt                   
                PullLong	strRESULT2

                PushLong	#strDATAOUT2
                _WriteCString
	jmp	mainMENU
	
*---

myBRUTAL	str	'BrutalDeluxe~MountIt~'
pGENESYS	strl	'/Projects/MountIt/Genesys.2mg'
pWRONGPATH	strl	'/Projects/Somewhere.2mg'

dataInMount	dw	2	; +0: word pCount
	adrl	pGENESYS	; +2: long pointer to pathname
	dw	noChange	; +6: word read/write mode defined by file access

dataInMount2	dw	2	; +0: word pCount
	adrl	pWRONGPATH	; +2: long pointer to pathname
	dw	noChange	; +6: word read/write mode defined by file access

dataOutMount	dw	117	; +0: recvCount
	ds	2	; +2: result code

dataInUnmount	dw	2	; +0: word pCount
	adrl	pGENESYS	; +2: long pointer to pathname
	dw	noChange	; +6: word read/write mode defined by file access

dataInUnmount2	dw	2	; +0: word pCount
	adrl	pWRONGPATH	; +2: long pointer to pathname
	dw	noChange	; +6: word read/write mode defined by file access

dataOutUnmount	dw	117	; +0: recvCount
	ds	2	; +2: result code

*----------------------------
* POLL DEVICES
*----------------------------
                                         
pollDEVICES     lda	#1             ; start with device 1
                sta	proDINFO+2     

]lp             jsl	GSOS           ; do a DInfo
                dw	$202c          
                adrl	proDINFO       
                bcc	found          

                cmp	#$0011         ; no more devices
                bne	loop           
                rts
   
loop            inc	proDINFO+2     
                bra	]lp       

*---------- Show device

found           lda	proDINFO+8     ; block device
                and	devMASK
                beq	loop           

                jsr	showDEVICEINFO 
                bra	loop           

*--- Sub routines
*
* x - $xxxx - .NAMEOFDEVICE

showDEVICEINFO  lda	proDINFO+2     
	sta	proDSTATUS+2
                pha                      ; from a word to a string
                pha                      
                pha                      
                _HexIt                   
                PullLong	strDEVID       

                PushLong	#strDEV        ; show the string
                _WriteCString                 

*--- characteristics

                lda	proDINFO+8     
                pha                      ; from a word to a string
                pha                      
                pha                      
                _HexIt                   
                PullLong	strDEVID       

                PushLong	#strDEV        ; show the string
                _WriteCString                 

*--- name
                                         
                lda	devINFO1       ; from a STRL to a STR
                xba                      
                sta	devINFO1       
                                         
                PushLong	#devINFO2      
                _WriteString                 

                lda	devINFO1       ; from a STR to a STRL
                xba                      
                sta	devINFO1       
                                         
*--- Get device status

	lda	proDINFO+20	; deviceID
	beq	sdi_next	; skip 5.25" disks

	jsl	GSOS	; DStatus
	dw	$202d
	adrl	proDSTATUS

	lda	proDLIST	; bit 4 is 1 if disk is in drive
	and	#dcONLINE
	beq	sdi_next

*--- Get volume name if disk is in drive

	jsl	GSOS
	dw	$2008
	adrl	proVOLUME
	bcs	sdi_next
	
	lda	volNAME1
	xba
	sta	volNAME1
	
	PushLong	#strSEPARATOR
	_WriteCString
	
	PushLong	#volNAME2
	_WriteString

	stz	volNAME1
	
*--- Next line please

sdi_next	PushWord	  #$0d           
	_WriteChar                 
	rts                      
                                         
*---------- Data
                                         
strDEV          asc	'$'            
strDEVID        asc	'0000 - '00    
strSEPARATOR	asc	' - '00

strDATAOUT	asc	'dataOut: recvCount $'
strRECVCOUNT	asc	'0000 - MountIt result $'
strRESULT	asc	'0000'0d00

strDATAOUT2	asc	'dataOut: recvCount $'
strRECVCOUNT2	asc	'0000 - MountIt result $'
strRESULT2	asc	'0000'0d00

*----------------------------
* TEXT ROUTINES
*----------------------------
                                         
*---------- Wait for a key
                                         
waitFORKEY      PushWord	#0             ; wait for key
                PushWord	#1             ; echo char
                _ReadChar                 
                                         
waitKEY1        lda	1,s            ; check CR
                and	#$ff           ; of typed
                sta	1,s            ; in char
                cmp	#$8d           
                beq	waitKEY9       
                                         
waitKEY8        PushWord	#$0d           ; return
                _WriteChar                 
                                         
waitKEY9        pla                      ; restore entered char
                rts                      
                                         
*----------------------------
* DATA
*----------------------------

*--- Text

strMAINMENU	asc	0d'Show devices'0d
	asc	'(c) 2023, Brutal Deluxe Software'0d
	asc	' 1. Show all devices'0d
	asc	' 2. Show block devices only'0d
	asc	' 3. Mount Genesys.2mg disk image'0d
	asc	' 4. Unmount Genesys.2mg disk image'0d
	asc	' 5. Mount fake disk image'0d
	asc	' 6. Unmount fake disk image'0d
	asc	' Q. Quit'0d00

*--- GS/OS

devMASK	dw	dcBLOCKDEVICE  ; default for block devices

proQUIT         dw	2              ; pcount
                ds	4              ; pathname
                ds	2              ; flags

proDINFO        dw	8              ; Parms for DInfo
                ds	2              ; 02 device num
                adrl	devINFO        ; 04 device name
                ds	2              ; 08 characteristics
                ds	4              ; 0A total blocks
                ds	2              ; 0E slot number
                ds	2              ; 10 unit number
                ds	2              ; 12 version
                ds	2              ; 14 device id

devINFO         dw	$0032          ; buffer size
devINFO1        db	$00            ; length
devINFO2        db	$00            
devINFO3        ds	$30            ; data

proDSTATUS	dw	5
	ds	2
	dw	$0000	; device status
	adrl	proDLIST
	adrl	32	; requestCount
	ds	4	; transferCount

proDLIST	ds	32	; +0: statusWord
			; +2: numBlocks
proVOLUME	dw	2
	adrl	devINFO1
	adrl	volNAME

volNAME	dw	$0032	; buffer size
volNAME1	db	$00	; length
volNAME2	db	$00            
volNAME3	ds	$30	; data

*----------
                                         
appID           ds	2              
myID            ds	2              
                                         
myDP            ds	2              
ptrBUFFER       ds	4              
haBUFFER        ds	4              
