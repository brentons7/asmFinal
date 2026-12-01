;
; finalProject.asm
;
; Created: 12/1/2026 1:43:00 PM
; Author : Diego, Nelson, Brenton
; Desc   : main file for our final assemby project: a traffic light crosswalk system

; vector table
;------------------------------------------
.org 0x0000                   
          JMP       main

.org OC1Aaddr
          JMP       timer_isr    

.org      INT_VECTORS_SIZE

; main program
;-------------------------------------------
main:
          LDI       R16, HIGH(RAMEND)             ;initialize stack
          OUT       SPH, R16
          LDI       R16, LOW(RAMEND)
          OUT       SPL, R16

          LDI       R16, 0b00111110               ;set leds as outputs
          OUT       DDRB, R16

          CBI       DDRD, DDD7                    ;make d7 an input for the button
          CBI       PORTD, PORTD7                 ;disable internal pull up

          LDI       R18, 0                        ;stores seconds passed

          LDI       R16, 0                        ;reset timer1 registers to 0
          STS       TCCR1A, R16
          STS       TCCR1B, R16
          STS       TCNT1H, R16
          STS       TCNT1L, R16

          LDI       R16, HIGH(62499)              ;set compare value for 1 second
          STS       OCR1AH, R16
          LDI       R16, LOW(62499)
          STS       OCR1AL, R16

          LDI       R16, (1<<OCIE1A)              ;enable compare match interrupts
          STS       TIMSK1, R16

          SEI                                     ;enable global interrupts

; state machine
;-------------------------------------------
green:
          LDI       R16, 0                        ;stop timer
          STS       TCCR1B, R16

          LDI       R16, 0b00100010               ;turn traffic light green and ped red
          OUT       PORTB, R16

wait_release:
          SBIC      PIND, PIND7                   ;skips once button is released
          RJMP      wait_release                  ;else waits

wait_press:
          SBIS      PIND, PIND7                   ;skips once button is pressed
          RJMP      wait_press                    ;else waits

yellow:
          CLI                                     ;disable interrupts

          LDI       R16, 0                        ;reset timer
          STS       TCNT1H, R16
          STS       TCNT1L, R16
          LDI       R18, 0                        ;reset seconds passed to 0

          LDI       R16, (1<<OCF1A)               ;clear compare match flag
          OUT       TIFR1, R16

          LDI       R16, 0b00010010               ;turn traffic light yellow and ped red
          OUT       PORTB, R16

          LDI       R16, (1<<WGM12)|(1<<CS12)     ;set CTC mode and prescaler to 256
          STS       TCCR1B, R16                   ;start timer

          SEI                                    ;enable global interrupts again

wait_yellow:
          CPI       R18, 2                        ;waits 2 seconds in yellow
          BRLO      wait_yellow                   

crosswalk:
          LDI       R16, 0b00001100               ;turn traffic light red and ped white
          OUT       PORTB, R16

wait_crosswalk:
          CPI       R18, 7                        ;keeps state for 7 seconds
          BRLO      wait_crosswalk         

clearance:
          LDI       R16, 0b00001010               ;turn both traffic and ped lights red
          OUT       PORTB, R16

wait_clearance:
          CPI       R18, 8                        ;wait 1 second with both lights red
          BRLO      wait_clearance

          RJMP      green                         ;return to green and wait for button

; timer ISR
;-------------------------------------------
timer_isr:                                        ; R18 is used as shared seconds counter
          PUSH      R16                           ;save original value of R16
          IN        R16, SREG                     ;copy status register into R16
          PUSH      R16                           ;save status flags on stack

          INC       R18                           ;add 1 to seconds passed

          POP       R16                           ;retrieve saved status flags
          OUT       SREG, R16                     ;restore status register
          POP       R16                           ;restore original value of R16

          RETI                                    ;return from ISR and enable interrupts
