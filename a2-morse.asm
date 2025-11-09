; a2_morse.asm
; CSC 230: Fall 2024
;
; Student name: Ken Wright
; Student ID: V01064317
; Date of completed work: October 31, 2024
;
; *******************************
; Code provided for Assignment #2
;
; Author: Mike Zastre (2024-Oct-09)
; 
; This skeleton of an assembly-language program is provided to help you
; begin with the programming tasks for A#2. As with A#1, there are 
; "DO NOT TOUCH" sections. You are *not* to modify the lines
; within these sections. The only exceptions are for specific
; changes announced on conneX or in written permission from the course
; instructor. *** Unapproved changes could result in incorrect code
; execution during assignment evaluation, along with an assignment grade
; of zero. ****
;
; I have added for this assignment an additional kind of section
; called "TOUCH CAREFULLY". The intention here is that one or two
; constants can be changed in such a section -- this will be needed
; as you try to test your code on different messages.
;


; =============================================
; ==== BEGINNING OF "DO NOT TOUCH" SECTION ====
; =============================================

.include "m2560def.inc"

.cseg
.equ S_DDRB=0x24
.equ S_PORTB=0x25
.equ S_DDRL=0x10A
.equ S_PORTL=0x10B

	
.org 0
	; Copy test encoding (of SOS) into SRAM
	;
	ldi ZH, high(TESTBUFFER)
	ldi ZL, low(TESTBUFFER)
	ldi r16, 0x30
	st Z+, r16
	ldi r16, 0x37
	st Z+, r16
	ldi r16, 0x30
	st Z+, r16
	clr r16
	st Z, r16

	; initialize run-time stack
	ldi r17, high(0x21ff)
	ldi r16, low(0x21ff)
	out SPH, r17
	out SPL, r16

	; initialize LED ports to output
	ldi r17, 0xff
	sts S_DDRB, r17
	sts S_DDRL, r17

; =======================================
; ==== END OF "DO NOT TOUCH" SECTION ====
; =======================================

; ***************************************************
; **** BEGINNING OF FIRST "STUDENT CODE" SECTION **** 
; ***************************************************

	; If you're not yet ready to execute the
	; encoding and flashing, then leave the
	; rjmp in below. Otherwise delete it or
	; comment it out.

	;rjmp stop
	;rjmp leds_on
	
	

    ; The following seven lines are only for testing of your
    ; code in part B. When you are confident that your part B
    ; is working, you can then delete these seven lines. 

	

   
; ***************************************************
; **** END OF FIRST "STUDENT CODE" SECTION ********** 
; ***************************************************


; ################################################
; #### BEGINNING OF "TOUCH CAREFULLY" SECTION ####
; ################################################

; The only things you can change in this section is
; the message (i.e., MESSAGE01 or MESSAGE02 or MESSAGE03,
; etc., up to MESSAGE09).
;

	; encode a message
	;
	ldi r17, high(MESSAGE03 << 1) 
	ldi r16, low(MESSAGE03 << 1)
	push r17
	push r16
	ldi r17, high(BUFFER01)
	ldi r16, low(BUFFER01)
	push r17
	push r16
	rcall encode_message
	pop r16
	pop r16
	pop r16
	pop r16

; ##########################################
; #### END OF "TOUCH CAREFULLY" SECTION ####
; ##########################################


; =============================================
; ==== BEGINNING OF "DO NOT TOUCH" SECTION ====
; =============================================
	; display the message three times
	;
	ldi r18, 3
main_loop:
	ldi r17, high(BUFFER01)
	ldi r16, low(BUFFER01)
	push r17
	push r16
	rcall flash_message
	dec r18
	tst r18
	brne main_loop


stop:
	rjmp stop
; =======================================
; ==== END OF "DO NOT TOUCH" SECTION ====
; =======================================


; ****************************************************
; **** BEGINNING OF SECOND "STUDENT CODE" SECTION **** 
; ****************************************************


flash_message: 
	push YH
	push YL 
	
	in YH, SPH ; initialize stack pointers using Y register
	in YL, SPL

	ldd r16, Y + 7 ; YH and YL will point to message address 
	ldd r17, Y + 6

	mov YH, r16
	mov YL, r17
	
flash:
	ld r16, Y+ ; loads r16 with encoded message value and if it's not the end of the message, calls morse_flash
	tst r16
	breq return_flash
	rcall morse_flash
	jmp flash 


return_flash:
	pop YL
	pop YH
	ret



morse_flash: 
	push r18
	push r22
	cpi r16, 0x0ff ; checks if value passed is a space
	breq space_case
	
	mov r22, r16
	mov r23, r16
	andi r22, 0b00001111 ; gives sequence of dots and dashes
	andi r23, 0b11110000 ; isolates sequnce length
	swap r23 ; gives length of sequence in usable form
	swap r22 ; makes the sequence readable R -> L
	ldi r18, 0x04
	sub r18, r23 ; gives the amount of leading zeroes that need we need to get rid of
	cpi r18, 0
	breq analyze_sequence

delete_leading_zeroes:
	lsl r22
	dec r18
	cpi r18, 0
	breq analyze_sequence
	brne delete_leading_zeroes
	
analyze_sequence:
	SBRC r22, 7 ; if MSB is 0, skips to flash dot instruction, if 1, flashes a dash
	rjmp case_dash ; flashes a dash is a 1 is read
	rjmp case_dot ; flashes a dot if a 0 is read

sequence_next:
	lsl r22
	dec r23
	cpi r23, 0
	brne analyze_sequence
	clz ; clears z register after r23 = 0 and the comparisson goes through
	rjmp return_flashes

case_dot:
	rcall leds_on
	rcall delay_short
	rcall leds_off
	rcall delay_long
	rjmp sequence_next


case_dash:
	rcall leds_on
	rcall delay_long
	rcall leds_off
	rcall delay_long
	rjmp sequence_next

space_case:
	rcall leds_off 
	rcall delay_long
	rcall delay_long
	rcall delay_long
	jmp return_flashes
	
	

return_flashes:
	rcall leds_off
	pop r22
	pop r18
	ret


; The function leds_on was built to take a value from the stack and turn on the amount of leds in r16 and turn on the amount of leds on in ascending order.	
leds_on:
	push r16 
	push r17
	push r19
	push r20
	ldi r16, 3 
	clr r17
	clr r19
	clr r20

first_4: ; loop value of r16 times to turn on LEDS
	lsr r19 
	lsr r19
	sbr r19, 0b10000000 ; set MSB in r19
	inc r17 
	cp r17, r16 ; if r16 equals r17, performs arithmetic to obtain the amount of lights left to turn on (if r16 > 4)
	brne first_4
	 
	subi r16, 4 
	cpi r16, 1 
	brge last_2 
	brlt return_lights

last_2: 
	sbr r20, 0b10100000 ; turning on the last 2 lights if need be
	lsr r20
	lsr r20
	dec r16
	cpi r16, 0
	brne last_2
	
return_lights:
	sts portl, r19
	out portb, r20
	pop r20
	pop r19
	pop r17
	pop r16

	ret


leds_off:
	push r16
	ldi r16, 0x00
	sts portl, r16
	out portb, r16
	pop r16
	ret



encode_message:
	in YH, SPH
	in YL, SPL

	ldd ZH, Y + 7 ; Y points at address of message01
	ldd ZL, Y + 6

	ldd XH, Y + 5 ; X points at address of BUFFER01
	ldd XL, Y + 4


encode_into_buffer:
	lpm r16, Z+ ; r16 becomes first letter of message
	tst r16
	breq return_encoded_message
	rcall letter_to_code
	st X+, r0 ; stores encoded letter to address of buffer
	jmp encode_into_buffer

return_encoded_message:
	ret	


letter_to_code: 
	push r18
	push r17
	push ZH
	push ZL

	ldi ZH, high(ITU_MORSE << 1) ; Z pointer points to address of ITU_MORSE
	ldi ZL, low(ITU_MORSE << 1)
	
	clr r17
	clr r18
	lpm r22, Z ; load r22 with first byte in ITU_MORSE ('A')

check_letter:
	tst r22
	breq return_letter
	cp r16, r22 ; checks if passed letter is equal to the current one pointed to in ITU_MORSE
	breq letters_equal
	cpi r16, 0x20  ; checks if there is a space using its ascii value
	breq if_space
	brne compare_next_letter


; boolean logic to check for a dot, dash or a 0	 
letters_equal:
	lpm r22, Z + 1
	cpi r22, 0b00101110 
	breq if_dot
	cpi r22, 0b00101101 
	breq if_dash
	cpi r22, 0 
	brne letters_equal
	breq return_letter


if_dot:
	inc r18
	lsl r17
	jmp letters_equal
	
	
if_dash:
	inc r18
	sec
	rol r17
	jmp letters_equal


compare_next_letter:
	adiw ZL, 8 ; increment Z pointer by 8, iterating to the next letter and load
	lpm r22, Z 
	tst r22 ; checks if the loop has gone to the end of ITU_MORSE
	brne check_letter


return_letter:
	swap r18 ; swap r18's value as it will become the upper nybble (sequence length)
	or r17, r18 ; combines to form encoded letter
	mov r0, r17
	jmp return_letter_encoded
	
if_space:
	ldi r17, 0xff
	mov r0, r17	


return_letter_encoded:
	pop ZL
	pop ZH
	pop r17
	pop r18

	ret	 


; **********************************************
; **** END OF SECOND "STUDENT CODE" SECTION **** 
; **********************************************


; =============================================
; ==== BEGINNING OF "DO NOT TOUCH" SECTION ====
; =============================================

delay_long:
	rcall delay
	rcall delay
	rcall delay
	ret

delay_short:
	rcall delay
	ret

; When wanting about a 1/5th of second delay, all other
; code must call this function
;
delay:
	rcall delay_busywait
	ret


; This function is ONLY called from "delay", and
; never directly from other code.
;
delay_busywait:
	push r16
	push r17
	push r18

	ldi r16, 0x08
delay_busywait_loop1:
	dec r16
	breq delay_busywait_exit
	
	ldi r17, 0xff
delay_busywait_loop2:
	dec	r17
	breq delay_busywait_loop1

	ldi r18, 0xff
delay_busywait_loop3:
	dec r18
	breq delay_busywait_loop2
	rjmp delay_busywait_loop3

delay_busywait_exit:
	pop r18
	pop r17
	pop r16
	ret


ITU_MORSE: .db "A", ".-", 0, 0, 0, 0, 0
	.db "B", "-...", 0, 0, 0
	.db "C", "-.-.", 0, 0, 0
	.db "D", "-..", 0, 0, 0, 0
	.db "E", ".", 0, 0, 0, 0, 0, 0
	.db "F", "..-.", 0, 0, 0
	.db "G", "--.", 0, 0, 0, 0
	.db "H", "....", 0, 0, 0
	.db "I", "..", 0, 0, 0, 0, 0
	.db "J", ".---", 0, 0, 0
	.db "K", "-.-", 0, 0, 0, 0
	.db "L", ".-..", 0, 0, 0
	.db "M", "--", 0, 0, 0, 0, 0
	.db "N", "-.", 0, 0, 0, 0, 0
	.db "O", "---", 0, 0, 0, 0
	.db "P", ".--.", 0, 0, 0
	.db "Q", "--.-", 0, 0, 0
	.db "R", ".-.", 0, 0, 0, 0
	.db "S", "...", 0, 0, 0, 0
	.db "T", "-", 0, 0, 0, 0, 0, 0
	.db "U", "..-", 0, 0, 0, 0
	.db "V", "...-", 0, 0, 0
	.db "W", ".--", 0, 0, 0, 0
	.db "X", "-..-", 0, 0, 0
	.db "Y", "-.--", 0, 0, 0
	.db "Z", "--..", 0, 0, 0
	.db 0, 0, 0, 0, 0, 0, 0, 0

MESSAGE01: .db "A A A", 0
MESSAGE02: .db "SOS", 0
MESSAGE03: .db "A BOX", 0
MESSAGE04: .db "DAIRY QUEEN", 0
MESSAGE05: .db "THE SHAPE OF WATER", 0, 0
MESSAGE06: .db "DEADPOOL AND WOLVERINE", 0, 0
MESSAGE07: .db "EVERYTHING EVERYWHERE ALL AT ONCE", 0
MESSAGE08: .db "O CANADA TERRE DE NOS AIEUX", 0
MESSAGE09: .db "HARD TO SWALLOW PILLS", 0

; First message ever sent by Morse code (in 1844)
MESSAGE10: .db "WHAT GOD HATH WROUGHT", 0


.dseg
BUFFER01: .byte 128
BUFFER02: .byte 128
TESTBUFFER: .byte 4

; =======================================
; ==== END OF "DO NOT TOUCH" SECTION ====
; =======================================
