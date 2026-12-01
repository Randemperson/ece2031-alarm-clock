
; ============================================================
; alarm_demo.asm
; SCOMP Alarm Clock Peripheral - Basic and Interactive Demo
;
; Role 4: SCOMP Software & Demo
;
; Demonstrates:
; 1. Set current time to 06:59:00
; 2. Set Alarm 1 to 07:00:00
; 3. Enable Alarm 1 and fast mode
; 4. Continuously display current time
; 5. Poll until an alarm rings
; 6. Turn on LEDs when alarm rings
; 7. Wait for SW0 OFF, then ON
; 8. Reset Alarm 1 and turn LEDs off
; 9. Continue displaying the current time
;
; Display arrangement remains unchanged for testing.
;
; Register map: BASE = 0x070
; ============================================================

ORG 0

Start:
    ; Clear the LEDs
    LOADI  0
    OUT    LEDs

    ; Set current time to 06:59:00
    LOAD   Time0659
    OUT    AC_Time

    ; Set Alarm 1 time to 07:00:00
    LOAD   Time0700
    OUT    AC_Alarm1

    LOADI  0
    OUT    AC_Alarm1Sec

    ; Enable Alarm 1
    ; All other alarm enable bits are zero
    LOAD   SetEnA1
    OUT    AC_AlarmSet

    ; Enable global clock/alarm operation and fast mode
    LOAD   GEnFast
    OUT    AC_GCtrl

; ============================================================
; MAIN POLLING LOOP
; ============================================================

Poll:
    ; Display hours and minutes
    IN     AC_Time
    OUT    Hex0

    ; Display seconds
    IN     AC_Sec
    OUT    Hex1

    ; Check whether any alarm is ringing
    IN     AC_GCtrl
    AND    GAnyRinging

    ; Continue polling if no alarm is ringing
    JZERO  Poll

; ============================================================
; ALARM ACTIVATED
; ============================================================

Ring:
    ; Turn on all 10 red LEDs
    LOAD   AllLEDs
    OUT    LEDs

; ============================================================
; WAIT FOR SWITCH 0 TO BE OFF
; Prevents immediate acknowledgment if SW0 starts ON.
; ============================================================

WaitRelease:
    ; Continue updating clock display
    IN     AC_Time
    OUT    Hex0

    IN     AC_Sec
    OUT    Hex1

    ; Read SW0
    IN     Switches
    AND    SwitchMask

    ; If SW0 is ON, continue waiting
    JNZ    WaitRelease

; ============================================================
; WAIT FOR SWITCH 0 TO TURN ON
; ============================================================

WaitForSwitch:
    ; Keep displaying the current time
    IN     AC_Time
    OUT    Hex0

    IN     AC_Sec
    OUT    Hex1

    ; Check SW0
    IN     Switches
    AND    SwitchMask

    ; Stay here until SW0 becomes ON
    JZERO  WaitForSwitch

; ============================================================
; ACKNOWLEDGE / RESET ALARM 1
; ============================================================

Acknowledge:
    ; Read all alarm enable settings
    IN     AC_AlarmSet

    ; Keep only persistent enable bits
    AND    EnMask

    ; Add RESET command for Alarm 1
    OR     ResetA1

    ; Write settings + Alarm 1 reset
    OUT    AC_AlarmSet

    ; Turn off LEDs
    LOADI  0
    OUT    LEDs

; ============================================================
; DONE - CONTINUOUSLY DISPLAY CLOCK
; ============================================================

Done:
    IN     AC_Time
    OUT    Hex0

    IN     AC_Sec
    OUT    Hex1

    JUMP   Done

; ============================================================
; TIME CONSTANTS (BCD HHMM)
; ============================================================

Time0659:       DW &H0659
Time0700:       DW &H0700

; ============================================================
; GLOBAL CONTROL
;
; Write bits:
; 0 = EN
; 1 = RESET ALL
; 2 = FAST
; 3 = CLEAR ERROR
;
; Read bits:
; 0 = EN
; 1 = ANY_RINGING
; 2 = FAST
; 3 = ERROR
; ============================================================

GEnFast:        DW &B0101
GResetKeep:     DW &B0111
GClearKeep:     DW &B1101

GAnyRinging:    DW &B0010
GError:         DW &B1000

; ============================================================
; ALARM SETTINGS
;
; Alarm n:
; EN bit    = 2(n-1)
; RESET bit = 2(n-1)+1
;
; Reading the register:
; EN bits stay in their normal positions.
; Odd-numbered bit positions report RINGING.
; ============================================================

SetEnA1:        DW &H0001
ResetA1:        DW &H0002
EnMask:         DW &H0555

; ============================================================
; LED AND SWITCH CONSTANTS
; ============================================================

AllLEDs:        DW &B1111111111
SwitchMask:     DW &H0001

; ============================================================
; STANDARD SCOMP I/O ADDRESSES
; ============================================================

Switches:       EQU 000
LEDs:           EQU 001
Timer:          EQU 002
Hex0:           EQU 004
Hex1:           EQU 005

; ============================================================
; ALARM CLOCK I/O ADDRESSES
; BASE = 0x070 = decimal 112
; ============================================================

AC_Time:        EQU 112
AC_Sec:         EQU 113
AC_GCtrl:       EQU 114
AC_AlarmSet:    EQU 115

AC_Alarm1:      EQU 116
AC_Alarm1Sec:   EQU 117

AC_Alarm2:      EQU 118
AC_Alarm2Sec:   EQU 119

AC_Alarm3:      EQU 120
AC_Alarm3Sec:   EQU 121

AC_Alarm4:      EQU 122
AC_Alarm4Sec:   EQU 123

AC_Alarm5:      EQU 124
AC_Alarm5Sec:   EQU 125

AC_Alarm6:      EQU 126
AC_Alarm6Sec:   EQU 127
