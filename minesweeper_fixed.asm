; *** SIMPLE MINES GAME (NASM VERSION) ***

SECTION .data
    ; Game settings
    grid_size   DB 4
    bombs_count DB 3
    health      DB 3

    grid        TIMES 256 DB 0     ; 16x16 max grid
    chosen_buffer TIMES 256 DB '$'  ; Buffer for revealed numbers string
    bomb_buffer TIMES 256 DB '$'    ; Buffer for bomb numbers string

    ; Messages
    title_msg    DB 0DH,0AH,'*** SIMPLE MINES GAME ***',0DH,0AH,'$'
    menu_msg1    DB 0DH,0AH,'1. Easy (2x2, 1 bombs, 1 health)',0DH,0AH,'$'
    menu_msg2    DB '2. Medium (4x4, 4 bombs, 4 health)',0DH,0AH,'$'
    menu_msg3    DB '3. Hard (8x8, 10 bombs, 5 health)',0DH,0AH,'$'
    menu_msg4    DB '4. Quit',0DH,0AH,'$'
    prompt_choice DB 'Choose: $'

    life_msg     DB 0DH,0AH,'Lives left: $'
    chosen_msg   DB 0DH,0AH,'Chosen numbers: $'
    bomb_msg     DB 0DH,0AH,'Bomb numbers: $'
    none_msg     DB 'None',0DH,0AH,'$'
    bomb_prompt1 DB 0DH,0AH,'Choose a number (1-'
    bomb_prompt2 DB '  ',') or q to quit:$'

    hit_msg      DB 0DH,0AH,'BOOM! You lost 1 life.',0DH,0AH,'$'
    safe_msg     DB 0DH,0AH,'Safe choice!',0DH,0AH,'$'
    gameover_msg DB 0DH,0AH,'GAME OVER!',0DH,0AH,'$'
    win_msg      DB 0DH,0AH,'YOU WIN!',0DH,0AH,'$'

    input_buf    db 4, 0, 0, 0, 0, 0
    menu_input_buf db 4, 0, 0, 0, 0, 0

    revealed     DB 0              ; Number of safe cells revealed

    ; Random number generator seed
    seed         DW 0

    reveal_all   DB 0              ; Flag to reveal all for end-game display

    newline_msg  DB 0DH,0AH,'$'

    temp_buf     DB ' ',' ',' ','$'

    cell_width   EQU 3             ; Fixed cell width for padding

SECTION .text
    ORG 100h ; .COM program

_start:
    ; Set fixed seed for static setup (same bombs every time)
    MOV WORD [seed], 42

MENU:
    MOV BH, 07h
    CALL CLEAR_SCREEN
    ; Display menu
    MOV DX, title_msg
    MOV AH, 09h
    INT 21h

    MOV DX, menu_msg1
    MOV AH, 09h
    INT 21h
    MOV DX, menu_msg2
    MOV AH, 09h
    INT 21h
    MOV DX, menu_msg3
    MOV AH, 09h
    INT 21h
    MOV DX, menu_msg4
    MOV AH, 09h
    INT 21h

    MOV DX, prompt_choice
    MOV AH, 09h
    INT 21h

    ; Read input with Enter key
    MOV DX, menu_input_buf
    MOV AH, 0Ah
    INT 21h

    ; Add newline
    MOV AH, 02h
    MOV DL, 0DH
    INT 21h
    MOV DL, 0AH
    INT 21h

    ; Get the first character from input buffer
    MOV AL, [menu_input_buf + 2]

    CMP AL, '1'
    JE EASY
    CMP AL, '2'
    JE MEDIUM
    CMP AL, '3'
    JE HARD
    CMP AL, '4'
    JE EXIT_GAME
    JMP MENU

EASY:
    MOV BYTE [grid_size], 2
    MOV BYTE [bombs_count], 1
    MOV BYTE [health], 1
    JMP START_GAME

MEDIUM:
    MOV BYTE [grid_size], 4
    MOV BYTE [bombs_count], 5
    MOV BYTE [health], 5
    JMP START_GAME

HARD:
    MOV BYTE [grid_size], 8
    MOV BYTE [bombs_count], 10
    MOV BYTE [health], 5
    JMP START_GAME

START_GAME:
    CALL INIT_GAME

    ; Update prompt: "Choose a number (1-XX):"
    MOV AL, [grid_size]
    MUL AL           ; AL = grid_size * grid_size
    CALL UPDATE_PROMPT

GAME_LOOP:
    MOV BH, 07h
    CALL CLEAR_SCREEN

    ; Check win
    MOV AL, [grid_size]
    MUL AL
    SUB AL, [bombs_count]
    CMP BYTE [revealed], AL
    JE PLAYER_WINS

    ; Check loss
    CMP BYTE [health], 0
    JLE PLAYER_LOSES

    ; Show lives
    MOV DX, life_msg
    MOV AH, 09h
    INT 21h
    MOV AL, [health]
    CALL PRINT_NUMBER

    ; Show grid
    MOV BYTE [reveal_all], 0
    CALL SHOW_GRID

    ; Show chosen numbers list
    CALL SHOW_CHOSEN

    ; Show prompt
    MOV DX, bomb_prompt1
    MOV AH, 09h
    INT 21h

    ; Read input
    CALL READ_NUMBER
    CMP AX, 0FFFFh ; Check for quit ('q' or 'Q')
    JE MENU        ; If quit, return to menu
    CMP AX, 0      ; Check for invalid input
    JE GAME_LOOP   ; If invalid input, loop again

    ; Convert to 0-based index
    DEC AX
    MOV SI, AX     ; SI holds the 0-based chosen index

    ; Bounds check
    MOV AL, [grid_size]
    MUL AL         ; AX = total_cells (grid_size * grid_size)
    CMP SI, AX
    JAE GAME_LOOP  ; If SI >= total_cells, invalid input

    ; Already revealed?
    MOV AL, [grid + SI]
    TEST AL, 40h   ; Check bit 6 (0100 0000b)
    JNZ GAME_LOOP  ; If already revealed, loop again

    ; Mark as revealed
    OR BYTE [grid + SI], 40h

    ; Bomb?
    TEST BYTE [grid + SI], 80h ; Check bit 7 (1000 0000b)
    JNZ HIT_BOMB

    ; Safe
    INC BYTE [revealed]
    MOV DX, safe_msg
    MOV AH, 09h
    INT 21h
    JMP GAME_LOOP

HIT_BOMB:
    DEC BYTE [health]
    MOV DX, hit_msg
    MOV AH, 09h
    INT 21h

    ; Show updated lives after hit
    MOV DX, life_msg
    MOV AH, 09h
    INT 21h
    MOV AL, [health]
    CALL PRINT_NUMBER

    JMP GAME_LOOP

PLAYER_LOSES:
    MOV BH, 40h   ; Bright red background
    CALL CLEAR_SCREEN
    CALL SET_RED_TEXT
    MOV DX, gameover_msg
    MOV AH, 09h
    INT 21h
    ; Play lose sound
    MOV AX, 600    ; Frequency for lose sound (slightly higher)
    MOV BX, 500    ; Duration in ms
    CALL PLAY_SOUND
    MOV AX, 400    ; Second tone (slightly higher)
    MOV BX, 500
    CALL PLAY_SOUND
    MOV BYTE [reveal_all], 1
    CALL SHOW_GRID
    CALL SHOW_BOMBS
    CALL SHOW_CHOSEN
    ; Wait for any keypress (Enter or other)
    MOV AH, 01h
    INT 21h
    CALL RESTORE_DEFAULT_TEXT
    JMP MENU

PLAYER_WINS:
    MOV BH, 20h   ; Green background
    CALL CLEAR_SCREEN
    CALL SET_GREEN_TEXT
    MOV DX, win_msg
    MOV AH, 09h
    INT 21h
    ; Play win sound
    MOV AX, 1000   ; Frequency for win sound
    MOV BX, 300    ; Duration in ms
    CALL PLAY_SOUND
    MOV AX, 1200   ; Second tone
    MOV BX, 300
    CALL PLAY_SOUND
    MOV AX, 1500   ; Third tone
    MOV BX, 300
    CALL PLAY_SOUND
    MOV BYTE [reveal_all], 1
    CALL SHOW_GRID
    CALL SHOW_BOMBS
    CALL SHOW_CHOSEN
    ; Wait for any keypress (Enter or other)
    MOV AH, 01h
    INT 21h
    CALL RESTORE_DEFAULT_TEXT
    JMP MENU

EXIT_GAME:
    MOV AH, 4Ch
    INT 21h

; ===================================================
; PROCEDURES
; ===================================================

; ============ CLEAR_SCREEN ============
; Clears the screen with given attribute in BH
CLEAR_SCREEN:
    PUSH AX
    PUSH CX
    PUSH DX
    MOV AH, 06h   ; Scroll up function
    XOR AL, AL    ; Clear entire window
    XOR CX, CX    ; Upper-left corner (0,0)
    MOV DL, 79    ; Lower-right column
    MOV DH, 24    ; Lower-right row
    INT 10h
    ; Move cursor to top-left
    MOV AH, 02h
    XOR BH, BH
    XOR DX, DX
    INT 10h
    POP DX
    POP CX
    POP AX
    RET

; ============ SET_RED_TEXT ============
; Sets text attribute to white text on red background
SET_RED_TEXT:
    PUSH AX
    PUSH BX
    MOV AX, 0920h ; Write character (space) with attribute
    MOV BL, 4Fh   ; White text (F) on red background (4)
    MOV CX, 2000  ; Approximate screen size (80x25)
    INT 10h
    ; Move cursor to top-left
    MOV AH, 02h
    XOR BH, BH
    XOR DX, DX
    INT 10h
    POP BX
    POP AX
    RET

; ============ SET_GREEN_TEXT ============
; Sets text attribute to black text on green background
SET_GREEN_TEXT:
    PUSH AX
    PUSH BX
    MOV AX, 0920h ; Write character (space) with attribute
    MOV BL, 2Fh   ; Black text (0) on green background (2)
    MOV CX, 2000  ; Approximate screen size (80x25)
    INT 10h
    ; Move cursor to top-left
    MOV AH, 02h
    XOR BH, BH
    XOR DX, DX
    INT 10h
    POP BX
    POP AX
    RET

; ============ RESTORE_DEFAULT_TEXT ============
; Restores default text attribute (white on black)
RESTORE_DEFAULT_TEXT:
    PUSH AX
    PUSH BX
    MOV AX, 0920h ; Write character (space) with attribute
    MOV BL, 07h   ; White text on black background
    MOV CX, 2000  ; Approximate screen size (80x25)
    INT 10h
    ; Move cursor to top-left
    MOV AH, 02h
    XOR BH, BH
    XOR DX, DX
    INT 10h
    POP BX
    POP AX
    RET

; ============ PLAY_SOUND ============
; Plays a sound with frequency in AX (Hz) and duration in BX (ms)
PLAY_SOUND:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    ; Calculate PIT divisor: 1193180 / frequency
    MOV DX, 0
    MOV CX, AX          ; CX = frequency
    MOV AX, 34DDh       ; Low word of 1193180
    MOV BX, 12h         ; High word of 1193180
    DIV CX              ; AX = 1193180 / frequency
    MOV CX, AX          ; CX = divisor

    ; Program PIT channel 2
    MOV AL, 0B6h        ; Set PIT to mode 3, channel 2
    OUT 43h, AL
    MOV AL, CL          ; Low byte of divisor
    OUT 42h, AL
    MOV AL, CH          ; High byte of divisor
    OUT 42h, AL

    ; Enable speaker
    IN AL, 61h          ; Read port 61h
    OR AL, 3            ; Set bits 0 and 1 (enable speaker and PIT)
    OUT 61h, AL

    ; Delay for duration (BX ms)
    MOV CX, BX          ; CX = milliseconds
DELAY_LOOP:
    PUSH CX
    MOV CX, 8000        ; Increased loop count for ~1ms in DOSBox
INNER_DELAY:
    NOP
    NOP
    LOOP INNER_DELAY
    POP CX
    LOOP DELAY_LOOP

    ; Disable speaker
    IN AL, 61h
    AND AL, 0FCh        ; Clear bits 0 and 1
    OUT 61h, AL

    ; Short pause (50ms) to separate tones
    MOV CX, 50          ; 50ms pause
PAUSE_LOOP:
    PUSH CX
    MOV CX, 8000
PAUSE_INNER:
    NOP
    NOP
    LOOP PAUSE_INNER
    POP CX
    LOOP PAUSE_LOOP

    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ GET_RANDOM_NUMBER ============
; Generates a pseudo-random number.
; Input: CX = maximum value (exclusive, i.e., 0 to CX-1)
; Output: AX = random number in range [0, CX-1]
GET_RANDOM_NUMBER:
    PUSH BX
    PUSH DX

    MOV AX, [seed]
    MOV BX, 25173  ; Multiplier (A)
    MUL BX         ; AX * BX = DX:AX (32-bit result)
    ADD AX, 13849  ; Additive constant (C)
    ADC DX, 0      ; Add carry to DX if AX overflowed

    ; The modulo M is implicitly 65536 for 16-bit arithmetic
    ; So DX:AX contains the new 32-bit seed
    MOV [seed], AX ; Store new seed (low word)

    ; Now take AX (the new seed) and modulo it by CX (range)
    XOR DX, DX     ; Clear DX for 16-bit division
    DIV CX         ; AX = AX / CX, DX = AX % CX
                   ; DX contains the remainder [0, CX-1]

    MOV AX, DX     ; Move remainder to AX (result)

    POP DX
    POP BX
    RET

; ============ INIT_GAME ============
; Clears grid and places bombs randomly
INIT_GAME:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Clear grid
    MOV CX, 256
    MOV DI, grid
    XOR AL, AL
CL_LOOP:
    MOV [DI], AL
    INC DI
    LOOP CL_LOOP

    MOV BYTE [revealed], 0 ; Reset revealed count

    ; Calculate total cells for bomb placement range
    MOV AL, [grid_size]
    MUL AL
    MOV CX, AX             ; CX = total_cells (max_index + 1)

    ; Place bombs randomly
    MOV BL, [bombs_count]  ; BL = number of bombs to place
PLACE_BOMBS_LOOP:
    CMP BL, 0
    JE PLACEMENT_DONE

    CALL GET_RANDOM_NUMBER ; AX = random cell index (0 to total_cells-1)
    MOV SI, AX             ; SI = random index

    ; Check if bomb already exists at this location
    MOV AL, [grid + SI]
    TEST AL, 80h           ; Check if bomb bit is set
    JNZ PLACE_BOMBS_LOOP   ; If it's a bomb, try another location

    ; Place bomb
    OR BYTE [grid + SI], 80h
    DEC BL                 ; Decrement bomb counter
    JMP PLACE_BOMBS_LOOP

PLACEMENT_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ PRINT_HORIZONTAL_BORDER ============
; Prints a horizontal border for the table: +---+---+...
PRINT_HORIZONTAL_BORDER:
    PUSH AX
    PUSH CX
    PUSH DX

    MOV CL, [grid_size]
    MOV AH, 02h
    MOV DL, '+'
    INT 21h

HOR_LOOP:
    MOV DL, '-'
    INT 21h
    INT 21h
    INT 21h
    MOV DL, '+'
    INT 21h
    DEC CL
    JNZ HOR_LOOP

    ; Newline after border
    MOV DX, newline_msg
    MOV AH, 09h
    INT 21h

    POP DX
    POP CX
    POP AX
    RET

; ============ SHOW_GRID ============
; Displays the grid as a table with borders, showing numbers for unrevealed, blanks for safe revealed, * for bombs (if revealed or reveal_all=1)
SHOW_GRID:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Print newline before grid
    MOV DX, newline_msg
    MOV AH, 09h
    INT 21h

    MOV CH, [grid_size]    ; CH = rows
    XOR BX, BX             ; BX = row

    CALL PRINT_HORIZONTAL_BORDER  ; Top border

ROW_LOOP:
    MOV AH, 02h
    MOV DL, '|'
    INT 21h

    MOV CL, [grid_size]    ; CL = cols
    XOR SI, SI             ; SI = col

COL_LOOP:
    MOV AX, BX             ; AX = row
    MUL BYTE [grid_size]   ; AX = row * grid_size
    ADD AX, SI             ; AX += col
    MOV DI, AX             ; DI = index

    MOV AL, [grid + DI]

    TEST AL, 40h           ; Is revealed?
    JNZ CHECK_BOMB

    CMP BYTE [reveal_all], 1
    JNE PRINT_CELL_NUM     ; If not reveal_all, print number

CHECK_BOMB:
    TEST AL, 80h           ; Is bomb?
    JNZ PRINT_CELL_BOMB

    ; Revealed safe: print "   "
    MOV AH, 02h
    MOV DL, ' '
    INT 21h
    INT 21h
    INT 21h
    JMP PRINT_SEPARATOR

PRINT_CELL_BOMB:
    ; Print " * "
    MOV AH, 02h
    MOV DL, ' '
    INT 21h
    MOV DL, '*'
    INT 21h
    MOV DL, ' '
    INT 21h
    JMP PRINT_SEPARATOR

PRINT_CELL_NUM:
    ; Print padded number (1-based)
    MOV AX, DI
    INC AX
    CALL PRINT_PADDED_NUMBER

PRINT_SEPARATOR:
    MOV AH, 02h
    MOV DL, '|'
    INT 21h

    INC SI                 ; Next col
    DEC CL
    JNZ COL_LOOP

    ; Newline after row
    MOV DX, newline_msg
    MOV AH, 09h
    INT 21h

    CALL PRINT_HORIZONTAL_BORDER  ; Border after row

    INC BX                 ; Next row
    DEC CH
    JNZ ROW_LOOP

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ PRINT_PADDED_NUMBER ============
; Prints AX (1-256) right-aligned to 3 characters with leading spaces
PRINT_PADDED_NUMBER:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    ; Initialize temp_buf to spaces
    MOV BYTE [temp_buf], ' '
    MOV BYTE [temp_buf+1], ' '
    MOV BYTE [temp_buf+2], ' '

    MOV DI, temp_buf + 2   ; Start from last position
    MOV BX, 10
    XOR CX, CX             ; Digit count

PP_CONV_LOOP:
    XOR DX, DX
    DIV BX                 ; AX = quot, DX = rem
    ADD DL, '0'
    MOV [DI], DL
    DEC DI
    INC CX
    CMP AX, 0
    JNE PP_CONV_LOOP

    ; Print the buffer
    MOV DX, temp_buf
    MOV AH, 09h
    INT 21h

    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ SHOW_CHOSEN ============
; Builds and displays a comma-separated string of revealed (safe) cell numbers.
SHOW_CHOSEN:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV DX, chosen_msg
    MOV AH, 09h
    INT 21h

    ; Clear chosen_buffer
    MOV DI, chosen_buffer
    MOV CX, 256
    MOV AL, '$'
CLEAR_CHOSEN_BUFFER:
    MOV [DI], AL
    INC DI
    LOOP CLEAR_CHOSEN_BUFFER

    MOV AL, [grid_size]
    MUL AL
    MOV CX, AX        ; CX = total cells
    XOR SI, SI        ; SI = 0-based grid index
    MOV DI, chosen_buffer ; Reset DI to start of buffer
    XOR BX, BX        ; BX = count

    MOV AH, 0         ; Flag for first number

BUILD_CHOSEN_LOOP:
    MOV AL, [grid + SI]
    TEST AL, 40h ; Check if revealed
    JZ SKIP_CHOSEN_CELL
    TEST AL, 80h ; Skip if bomb
    JNZ SKIP_CHOSEN_CELL

    ; Add separator if not first
    CMP AH, 1
    JNE FIRST_CHOSEN
    MOV BYTE [DI], ','
    INC DI
    MOV BYTE [DI], ' '
    INC DI
FIRST_CHOSEN:
    MOV AH, 1

    INC BX
    MOV AX, SI
    INC AX
    CALL NUMBER_TO_ASCII_BUFFER

SKIP_CHOSEN_CELL:
    INC SI
    LOOP BUILD_CHOSEN_LOOP

    CMP BX, 0
    JE PRINT_CHOSEN_NONE

    MOV DX, chosen_buffer
    MOV AH, 09h
    INT 21h
    MOV AH, 02h
    MOV DL, 0DH
    INT 21h
    MOV DL, 0AH
    INT 21h
    JMP SHOW_CHOSEN_DONE

PRINT_CHOSEN_NONE:
    MOV DX, none_msg
    MOV AH, 09h
    INT 21h

SHOW_CHOSEN_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ SHOW_BOMBS ============
; Builds and displays a comma-separated string of bomb cell numbers.
SHOW_BOMBS:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV DX, bomb_msg
    MOV AH, 09h
    INT 21h

    ; Clear bomb_buffer
    MOV DI, bomb_buffer
    MOV CX, 256
    MOV AL, '$'
CLEAR_BOMB_BUFFER:
    MOV [DI], AL
    INC DI
    LOOP CLEAR_BOMB_BUFFER

    MOV AL, [grid_size]
    MUL AL
    MOV CX, AX        ; CX = total cells
    XOR SI, SI        ; SI = 0-based grid index
    MOV DI, bomb_buffer ; Reset DI to start of buffer
    XOR BX, BX        ; BX = count

    MOV AH, 0         ; Flag for first number

BUILD_BOMB_LOOP:
    TEST BYTE [grid + SI], 80h ; Check if bomb
    JZ SKIP_BOMB_CELL

    ; Add separator if not first
    CMP AH, 1
    JNE FIRST_BOMB
    MOV BYTE [DI], ','
    INC DI
    MOV BYTE [DI], ' '
    INC DI
FIRST_BOMB:
    MOV AH, 1

    INC BX
    MOV AX, SI
    INC AX
    CALL NUMBER_TO_ASCII_BUFFER

SKIP_BOMB_CELL:
    INC SI
    LOOP BUILD_BOMB_LOOP

    CMP BX, 0
    JE PRINT_BOMB_NONE

    MOV DX, bomb_buffer
    MOV AH, 09h
    INT 21h
    MOV AH, 02h
    MOV DL, 0DH
    INT 21h
    MOV DL, 0AH
    INT 21h
    JMP SHOW_BOMB_DONE

PRINT_BOMB_NONE:
    MOV DX, none_msg
    MOV AH, 09h
    INT 21h

SHOW_BOMB_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ NUMBER_TO_ASCII_BUFFER ============
; Converts AX (number) to ASCII string and writes to [DI].
; DI is modified (advanced).
NUMBER_TO_ASCII_BUFFER:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI 

    SUB SP, 8 
    MOV BP, SP 

    MOV BX, 10
    XOR CX, CX 
NTA_DIGIT:
    XOR DX, DX
    DIV BX     
    PUSH DX    
    INC CX
    CMP AX, 0
    JNE NTA_DIGIT

NTA_PRINT_LOOP:
    POP DX     
    ADD DL, '0' 
    MOV [DI], DL 
    INC DI
    LOOP NTA_PRINT_LOOP

    ADD SP, 8 
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ UPDATE_PROMPT ============
; Takes number in AL (grid_size^2) and updates bomb_prompt2
; with its ASCII representation.
UPDATE_PROMPT:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    MOV DI, bomb_prompt2
    MOV BX, 10
    XOR CX, CX 
    XOR AH, AH 

UP_DIGITS:
    XOR DX, DX 
    DIV BX     
    PUSH DX    
    INC CX
    CMP AX, 0
    JNE UP_DIGITS

    MOV AX, 3
    SUB AX, CX 
    MOV BH, AL 
UP_SPACE:
    CMP BH, 0
    JE UP_NUM
    MOV BYTE [DI], ' '
    INC DI
    DEC BH
    JMP UP_SPACE

UP_NUM:
    POP DX
    ADD DL, '0'
    MOV [DI], DL
    INC DI
    LOOP UP_NUM

    MOV BYTE [DI], ')'
    INC DI
    MOV BYTE [DI], ' '
    INC DI
    MOV BYTE [DI], 'o'
    INC DI
    MOV BYTE [DI], 'r'
    INC DI
    MOV BYTE [DI], ' '
    INC DI
    MOV BYTE [DI], 'q'
    INC DI
    MOV BYTE [DI], ' '
    INC DI
    MOV BYTE [DI], 't'
    INC DI
    MOV BYTE [DI], 'o'
    INC DI
    MOV BYTE [DI], ' '
    INC DI
    MOV BYTE [DI], 'q'
    INC DI
    MOV BYTE [DI], 'u'
    INC DI
    MOV BYTE [DI], 'i'
    INC DI
    MOV BYTE [DI], 't'
    INC DI
    MOV BYTE [DI], ':'
    INC DI
    MOV BYTE [DI], '$' 

    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ PRINT_NUMBER ============
; Prints the 8-bit number in AL to console.
PRINT_NUMBER:
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    XOR AH, AH 
    MOV BX, 10
    XOR CX, CX 

PN_DIGIT:
    XOR DX, DX 
    DIV BX     
    PUSH DX    
    INC CX
    CMP AX, 0
    JNE PN_DIGIT

PN_PRINT:
    POP DX     
    ADD DL, '0' 
    MOV AH, 02h 
    INT 21h
    LOOP PN_PRINT

    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET

; ============ READ_NUMBER ============
; Reads a number from console (up to 3 digits) or 'q'/'Q' and returns in AX.
; Returns 0 for invalid input, 0FFFFh for quit, or number (1 to grid_size^2).
READ_NUMBER:
    PUSH BX
    PUSH CX
    PUSH SI

    MOV DX, input_buf  
    MOV AH, 0Ah        
    INT 21h

    MOV AH, 02h
    MOV DL, 0DH
    INT 21h
    MOV DL, 0AH
    INT 21h

    MOV SI, input_buf + 2
    XOR AX, AX 
    XOR CX, CX
    MOV CL, [input_buf + 1] 

    CMP CL, 0
    JE RN_INVALID_NO_INPUT 

    ; Check for 'q' or 'Q'
    CMP CL, 1
    JNE RN_NOT_QUIT
    MOV BL, [SI]
    CMP BL, 'q'
    JE RN_QUIT
    CMP BL, 'Q'
    JE RN_QUIT

RN_NOT_QUIT:
    ; Parse number
RN_LOOP:
    CMP CL, 0          
    JE RN_DONE         

    MOV BL, [SI]       
    CMP BL, 0DH        
    JE RN_DONE

    CMP BL, '0'
    JB RN_INVALID
    CMP BL, '9'
    JA RN_INVALID

    SUB BL, '0'        
    PUSH BX            
    MOV BX, 10         
    MUL BX             
    POP BX             
    JC RN_INVALID      

    ADD AL, BL         
    ADC AH, 0          
    JC RN_INVALID      

    INC SI             
    DEC CL             
    JMP RN_LOOP

RN_DONE:
    PUSH AX 
    MOV AL, [grid_size]
    MUL AL             
    MOV DX, AX         
    POP AX             

    CMP AX, DX         
    JA RN_INVALID      
    CMP AX, 0          
    JE RN_INVALID

    POP SI
    POP CX
    POP BX
    RET

RN_QUIT:
    MOV AX, 0FFFFh     ; Special value to indicate quit
    POP SI
    POP CX
    POP BX
    RET

RN_INVALID:
RN_INVALID_NO_INPUT:
    XOR AX, AX         ; Return 0 for invalid input
    POP SI
    POP CX
    POP BX
    RET