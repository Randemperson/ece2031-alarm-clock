
; alarm_demo.asm
; SCOMP Alarm Clock Demo
; Set time to 06:59:00, alarm 1 at 07:00:00
; Enable alarm 1 and fast mode, poll for ringing
; Wait for SW0 before resetting the alarm

ORG 0

Start:
    LOAD   Time0658
    OUT    AC_Time          ; also resets seconds to 00

    LOAD   Time0700
    OUT    AC_Alarm1        ; alarm 1 hours/minutes
	
	LOAD   Time0705
    OUT    AC_Alarm2        ; alarm 1 hours/minutes
	
	LOAD   Time0714
    OUT    AC_Alarm3        ; alarm 1 hours/minutes
	
	LOAD   Time0727
    OUT    AC_Alarm4        ; alarm 1 hours/minutes
	
	LOAD   Time0731
    OUT    AC_Alarm5        ; alarm 1 hours/minutes
	
	LOAD   Time0800
    OUT    AC_Alarm6        ; alarm 1 hours/minutes

    LOAD   EnMask
    OUT    AC_AlarmSet      ; enable all alarms

	LOAD   GEn
	OUT    AC_GCtrl			; global enable

	IN     Switches
	AND    Switch9Mask
	JZERO  Poll

	CALL	EnableFast

Poll:
    IN     AC_Time
	SHIFT  8
	AND    MinuteMask
	STORE  MinuteSec
	IN 	   AC_Sec
	ADD    MinuteSec
    OUT    Hex0

    IN     AC_Time
	SHIFT  -8
    OUT    Hex1


	
    IN     AC_AlarmSet        ; read side of Global Control has ANY_RINGING
	AND	   ResetAll
	XOR	   FinishedAlarms
    JZERO  Poll

Ring:
	IN     AC_Time
	SHIFT  8
	AND    MinuteMask
	STORE  MinuteSec
	IN 	   AC_Sec
	ADD    MinuteSec
    OUT    Hex0

    IN     AC_Time
	SHIFT  -8
    OUT    Hex1
	
	IN		AC_AlarmSet
	AND     Alarm1Mask
	JNZ		Ring1
	
	IN		AC_AlarmSet
	AND     Alarm2Mask
	JNZ		Ring2
	
	IN		AC_AlarmSet
	AND     Alarm3Mask
	JNZ		Ring3
	
	IN		AC_AlarmSet
	AND     Alarm4Mask
	JNZ		Ring4
	
	IN		AC_AlarmSet
	AND     Alarm5Mask
	JNZ		Ring5
	
	LOAD	LEDs
	OR		LED5
	OUT     LEDs
	JUMP	WaitForSwitch
	
	
Ring1:
	IN     AC_AlarmSet        ; read side of Global Control has ANY_RINGING
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LEDs
	OR      LED0
	OUT     LEDs
	JUMP	Poll
	
Ring2:
	IN     AC_AlarmSet        ; read side of Global Control has ANY_RINGING
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LEDs
	OR		LED1
	OUT     LEDs
	JUMP	Poll
	
Ring3:
	IN     AC_AlarmSet        ; read side of Global Control has ANY_RINGING
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD 	LEDs
	OR		LED2
	OUT     LEDs
	JUMP	Poll
	
Ring4:
	IN     AC_AlarmSet        ; read side of Global Control has ANY_RINGING
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD 	LEDs
	OR		LED3
	OUT     LEDs
	JUMP	Poll
	
Ring5:
	IN     AC_AlarmSet        ; read side of Global Control has ANY_RINGING
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD 	LEDs
	OR		LED4
	OUT     LEDs
	JUMP	Poll

WaitForSwitch:
	IN     AC_Time
	SHIFT  8
	AND    MinuteMask
	STORE  MinuteSec
	IN 	   AC_Sec
	ADD    MinuteSec
    OUT    Hex0

    IN     AC_Time
	SHIFT  -8
    OUT    Hex1
	
    IN     Switches
    AND    SwitchMask
    JZERO  WaitForSwitch

    ; Reset only alarm 1, keeping every alarm's EN bit as it is.
    ; Reading Alarm Settings gives RINGING in the RESET positions, so mask
    ; down to the EN bits first or every ringing alarm would be reset.
    LOAD   ResetAll
    OUT    AC_AlarmSet

    LOADI  0
    OUT    LEDs
    JUMP   Start

EnableFast:
	LOAD   GEnFast
    OUT    AC_GCtrl         ; fast mode
	RETURN

; Data constants
Time0658:    DW &H0658
Time0700:    DW &H0700
Time0705:    DW &H0705
Time0714:    DW &H0714
Time0727:    DW &H0727
Time0731:    DW &H0731
Time0800:    DW &H0800

; GLOBAL CONTROL (0x072) write: bit 0 EN, bit 1 RESET (all alarms), bit 2 FAST, bit 3 CLEAR_ERR
; EN and FAST are levels, so every write must include them.
GEn:         DW &B0001
GEnFast:     DW &B0101
GResetKeep:  DW &B0111
GClearKeep:  DW &B1101
; GLOBAL CONTROL read: bit 0 EN, bit 1 ANY_RINGING, bit 2 FAST, bit 3 ERROR
GAnyRinging: DW &B0010
GError:      DW &B1000

; ALARM SETTINGS (0x073): alarm n uses bit 2(n-1) for EN and bit 2(n-1)+1
; for RESET (write) / RINGING (read). All EN bits are levels.
ResetAll:    DW &H0AAA
EnMask:      DW &H0555      ; all six EN bits

LED0:     DW &B0000000001
LED1:     DW &B0000000010
LED2:     DW &B0000000100
LED3:     DW &B0000001000
LED4:     DW &B0000010000
LED5:     DW &B0000100000

Alarm1Mask:  DW &H0002
Alarm2Mask:  DW &H0008
Alarm3Mask:  DW &H0020
Alarm4Mask:  DW &H0080
Alarm5Mask:  DW &H0200
Alarm6Mask:  DW &H0800
Switch9Mask: DW &B1000000000
SwitchMask:  DW &H0001

MinuteMask:  DW &HFF00
MinuteSec:   DW &H0000

; Standard SCOMP I/O
Switches:    EQU 000
LEDs:        EQU 001
Timer:       EQU 002
Hex0:        EQU 004
Hex1:        EQU 005

; Alarm peripheral I/O addresses
; These must match alarm_clock_io.vhd
; BASE = 0x070 (decimal 112). Allowed range is 0x070-0x07F.
AC_Time:      EQU 112       ; 0x070
AC_Sec:       EQU 113       ; 0x071
AC_GCtrl:     EQU 114       ; 0x072
AC_AlarmSet:  EQU 115       ; 0x073
AC_Alarm1:    EQU 116       ; 0x074
AC_Alarm1Sec: EQU 117       ; 0x075
AC_Alarm2:    EQU 118       ; 0x076
AC_Alarm2Sec: EQU 119       ; 0x077
AC_Alarm3:    EQU 120       ; 0x078
AC_Alarm3Sec: EQU 121       ; 0x079
AC_Alarm4:    EQU 122       ; 0x07A
AC_Alarm4Sec: EQU 123       ; 0x07B
AC_Alarm5:    EQU 124       ; 0x07C
AC_Alarm5Sec: EQU 125       ; 0x07D
AC_Alarm6:    EQU 126       ; 0x07E
AC_Alarm6Sec: EQU 127       ; 0x07F
