
; alarm_demo.asm
; SCOMP Alarm Clock Demo
; Set time to 22:00:00 and six alarms from 22:05 to 01:30, so the clock
; rolls over midnight during the demo (alarm 4 is at 00:00:00).
; SW9 up = fast mode (one minute per second), SW9 down = real time.
; SW9 is checked all the time, so the speed can be changed while it runs.
; Each alarm lights its own LED (alarm 1 = LED0 ... alarm 6 = LED5) and the
; LED stays on. After alarm 6, raise SW0 to reset everything and start again.

ORG 0

Start:
    LOADI  0
    STORE  LedState         ; no LEDs lit yet
    STORE  FinishedAlarms   ; no alarm has rung yet

    LOAD   Time2200
    OUT    AC_Time          ; also resets seconds to 00

    LOAD   Time2205
    OUT    AC_Alarm1        ; alarm 1 hours/minutes
	
	LOAD   Time2240
    OUT    AC_Alarm2        ; alarm 1 hours/minutes
	
	LOAD   Time2320
    OUT    AC_Alarm3        ; alarm 1 hours/minutes
	
	LOAD   Time0000
    OUT    AC_Alarm4        ; alarm 1 hours/minutes
	
	LOAD   Time0040
    OUT    AC_Alarm5        ; alarm 1 hours/minutes
	
	LOAD   Time0130
    OUT    AC_Alarm6        ; alarm 1 hours/minutes

    LOAD   EnMask
    OUT    AC_AlarmSet      ; enable all alarms

Poll:
	CALL   SetSpeed         ; global enable, and fast or real time from SW9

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

    ; The RINGING bits of Alarm Settings, compared with what we saw last time.
    ; Any change (an alarm starting or stopping) sends us to Ring.
    IN     AC_AlarmSet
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
	
	IN		AC_AlarmSet
	AND     Alarm6Mask
	JNZ		Ring6
	
	; Nothing is ringing, so the change was an alarm stopping (60 s timeout).
	; Remember the new state and keep polling. The LEDs stay as they are.
	IN     AC_AlarmSet
	AND	   ResetAll
	STORE  FinishedAlarms
	JUMP	Poll
	
Ring6:
	LOAD	LedState
	OR		LED5
	STORE   LedState
	OUT     LEDs
	JUMP	WaitForSwitch
	
	
Ring1:
	IN     AC_AlarmSet
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LedState
	OR      LED0
	STORE   LedState
	OUT     LEDs
	JUMP	Poll
	
Ring2:
	IN     AC_AlarmSet
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LedState
	OR		LED1
	STORE   LedState
	OUT     LEDs
	JUMP	Poll
	
Ring3:
	IN     AC_AlarmSet
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LedState
	OR		LED2
	STORE   LedState
	OUT     LEDs
	JUMP	Poll
	
Ring4:
	IN     AC_AlarmSet
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LedState
	OR		LED3
	STORE   LedState
	OUT     LEDs
	JUMP	Poll
	
Ring5:
	IN     AC_AlarmSet
	AND	   ResetAll
	STORE  FinishedAlarms
	LOAD	LedState
	OR		LED4
	STORE   LedState
	OUT     LEDs
	JUMP	Poll

WaitForSwitch:
	CALL   SetSpeed         ; SW9 still works while waiting for SW0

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

; Set the clock speed from SW9. Called on every pass of the polling loops.
; EN and FAST are levels, so each write to Global Control carries both.
SetSpeed:
	IN     Switches
	AND    Switch9Mask
	JZERO  SetSlow
	LOAD   GEnFast
	OUT    AC_GCtrl         ; SW9 up: global enable + fast mode
	RETURN
SetSlow:
	LOAD   GEn
	OUT    AC_GCtrl         ; SW9 down: global enable, real-time speed
	RETURN

; Data constants
Time2200:    DW &H2200
Time2205:    DW &H2205
Time2240:    DW &H2240
Time2320:    DW &H2320
Time0000:    DW &H0000
Time0040:    DW &H0040
Time0130:    DW &H0130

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

; Program state
LedState:       DW 0       ; LED pattern currently shown (LEDs is an IO address, so it cannot be LOADed)
FinishedAlarms: DW 0       ; RINGING bits of Alarm Settings as last seen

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
