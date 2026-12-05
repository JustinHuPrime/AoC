extern exit, mmap, putlong, newline, alloc, countc

section .text

%define currChar r12
%define buttons r13
%define visited rbp
%define todo rbx
%define currEntry r12
%define currButton r14

;; type digit = 0..9

global _start:function
_start:
  mov rdi, [rsp + 16]
  call mmap

  ; sub rsp, 0
  ;; slots

  mov currChar, rax
  lea rsi, [rax + rdx]

  ; count number of buttons
  mov rdi, currChar
  mov dl, '['
  call countc

  ; allocate 16 bytes (sizeof(lambda)) per button, plus null terminator
  lea rdi, [rax + 1]
  shl rdi, 4
  call alloc
  mov buttons, rax

  ; parse the buttons
  mov rcx, 0
.parseLoop:

  inc currChar ; skip '['

  cmp BYTE [currChar], 'o'
  jne .notOct

  mov rax, lambda_oct
  mov [buttons + rcx + 0], rax
  ; mov [buttons + rcx + 8], void
  add currChar, 4

  jmp .endParseCases
.notOct:

  cmp BYTE [currChar], 'b'
  jne .notBksp

  mov rax, lambda_bksp
  mov [buttons + rcx + 0], rax
  ; mov [buttons + rcx + 8], void
  add currChar, 5

  jmp .endParseCases
.notBksp:

  cmp BYTE [currChar], '*'
  jne .notMul

  mov rax, lambda_mula
  mov [buttons + rcx + 0], rax
  movzx rax, BYTE [currChar + 1]
  sub rax, '0'
  mov [buttons + rcx + 8], rax
  add currChar, 3

  jmp .endParseCases
.notMul:

  cmp BYTE [currChar], '/'
  jne .notDiv

  mov rax, lambda_diva
  mov [buttons + rcx + 0], rax
  movzx rax, BYTE [currChar + 1]
  sub rax, '0'
  mov [buttons + rcx + 8], rax
  add currChar, 3

  jmp .endParseCases
.notDiv:

  cmp BYTE [currChar + 1], '-'
  jne .notReplace

  mov rax, lambda_atob
  mov [buttons + rcx + 0], rax
  mov al, BYTE [currChar]
  sub al, '0'
  mov [buttons + rcx + 8 + 0], al
  mov al, BYTE [currChar + 3]
  sub al, '0'
  mov [buttons + rcx + 8 + 1], al
  add currChar, 5

  jmp .endParseCases
.notReplace:

  ; has to be append
  mov rax, lambda_a
  mov [buttons + rcx + 0], rax
  movzx rax, BYTE [currChar]
  sub rax, '0'
  mov [buttons + rcx + 8 + 0], rax
  add currChar, 2

.endParseCases:
  add rcx, 16

  mov al, [currChar] ; consume trailing whitespace
  inc currChar

  cmp al, 0xa
  jne .parseLoop

  ;; struct TodoEntry {
  ;;   next: *TodoEntry
  ;;   digits: *[digit]
  ;;   depth: u64
  ;;   prev: *TodoEntry
  ;; }
%define todoEntrySize (8 + 16 + 8 + 8)
%define todoEntryNext 0
%define todoEntryDigitsPtr (8 + 0)
%define todoEntryDigitsMeta (8 + 8)
%define todoEntryDepth (8 + 16)
%define todoEntryPrev (8 + 16 + 8)

  ;; struct VisitedEntry {
  ;;   next: *VisitedEntry
  ;;   data: u64
  ;; }
%define visitedEntrySize (8 + 8)
%define visitedEntryNext 0
%define visitedEntryData 8

  ; traverse graph
  mov rdi, todoEntrySize
  call alloc
  mov todo, rax
  mov [todo + todoEntryNext], todo
  mov QWORD [todo + todoEntryDigitsPtr], 0xdead
  mov QWORD [todo + todoEntryDigitsMeta], 0xdead
  mov QWORD [todo + todoEntryDepth], 0xdead
  mov [todo + todoEntryPrev], todo

  mov rdi, todoEntrySize
  call alloc
  mov [rax + todoEntryNext], todo
  mov rdx, [rax + todoEntryNext]
  mov [rdx + todoEntryPrev], rax
  mov [rax + todoEntryPrev], todo
  mov rdx, [rax + todoEntryPrev]
  mov [rdx + todoEntryNext], rax
  mov QWORD [rax + todoEntryDigitsPtr], 0
  mov QWORD [rax + todoEntryDigitsMeta], 0
  mov QWORD [rax + todoEntryDepth], 0

  mov visited, 0

.traverseLoop:
  ; pop an element off the todo list
  mov currEntry, [todo + todoEntryNext]
  mov rax, [currEntry + todoEntryPrev]
  mov rdx, [currEntry + todoEntryNext]
  mov [rax + todoEntryNext], rdx
  mov [rdx + todoEntryPrev], rax

  ; check if we've visited this before, and append if we haven't
  mov rdi, [currEntry + todoEntryDigitsPtr]
  mov rsi, [currEntry + todoEntryDigitsMeta]
  call digits_tolong

  mov rdx, visited
.checkVisitedLoop:
  test rdx, rdx
  jz .checkVisitedLoopEnd

  cmp [rdx + visitedEntryData], rax
  je .continueTraverseLoop
  mov rdx, [rdx + visitedEntryNext]

  jmp .checkVisitedLoop
.checkVisitedLoopEnd:

  ; append rax to visited
  push rax
  mov rdi, visitedEntrySize
  call alloc
  mov [rax + visitedEntryNext], visited
  mov visited, rax
  pop rax
  mov [visited + visitedEntryData], rax

  ; check if we're too deep, skip if we are
  cmp QWORD [currEntry + todoEntryDepth], 3
  jae .continueTraverseLoop

  ; for each button, apply and append it to the end of the todo list

  mov currButton, buttons
.applyButtonLoop:

  mov rdi, todoEntrySize
  call alloc
  mov r15, rax

  mov rdx, [currEntry + todoEntryDepth]
  inc rdx
  mov [r15 + todoEntryDepth], rdx

  mov [r15 + todoEntryNext], todo ; new->next = todo
  mov rax, [todo + todoEntryPrev]
  mov [r15 + todoEntryPrev], rax ; new->prev = todo->prev

  mov [todo + todoEntryPrev], r15 ; new->next->prev = new
  mov rax, [r15 + todoEntryPrev]
  mov [rax + todoEntryNext], r15 ; new->prev->next = new

  mov rdi, [currButton + 8]
  mov rsi, [currEntry + todoEntryDigitsPtr]
  mov rdx, [currEntry + todoEntryDigitsMeta]
  call [currButton + 0]

  mov [r15 + todoEntryDigitsPtr], rax
  mov [r15 + todoEntryDigitsMeta], rdx

  add currButton, 16

  cmp QWORD [currButton], 0
  jne .applyButtonLoop

.continueTraverseLoop:
  cmp [todo + todoEntryNext], todo
  jne .traverseLoop

  ; sum up visited
  mov rdi, 0
  mov rdx, visited
.sumVisitedLoop:
  test rdx, rdx
  jz .sumVisitedLoopEnd

  add rdi, [rdx + visitedEntryData]
  mov rdx, [rdx + visitedEntryNext]

  jmp .sumVisitedLoop
.sumVisitedLoopEnd:

  ; mov rdi, rdi
  call putlong
  call newline

  mov dil, 0
  call exit

;; type *[digit]
;; least significant digit at offset 0

;; (rdi, rsi): *const [digit]
;; returns (rax, rdx): *[digit]
; digits_clone:
;   sub rsp, 16
;   ;; slots
;   ;; rsp + 0 = digits

;   ; save args
;   mov [rsp + 0 + 0], rdi
;   mov [rsp + 0 + 8], rsi

;   ; allocate buffer
;   mov rdi, rsi
;   call alloc
;   mov rdx, [rsp + 0 + 8]

;   ; copy
;   mov rcx, rdx
;   mov rsi, [rsp + 0 + 0]
;   mov rdi, rax
;   rep movsb

;   add rsp, 16
;   ret

;; (rdi, rsi): *const [digit]
digits_tolong:
  mov rax, 0 ; rax = accumulator
  mov rcx, 10 ; rcx = const 10
  add rsi, rdi ; rsi = end (most significant digit)
.loop:
  cmp rsi, rdi
  je .loopEnd

  dec rsi

  mul rcx
  movzx rdx, BYTE [rsi]
  add rax, rdx

  jmp .loop
.loopEnd:

  ret

;; rdi: u64
;; returns (rax, rdx): *[digit]
digits_fromlong:
  sub rsp, 8
  ;; slots
  ;; rsp + 0 = input

  mov [rsp + 0], rdi

  mov rdi, 20 ; strlen("18446744073709551616")
  call alloc
  mov rdi, rax ; (rdi, rsi): *[digit] = retval
  mov rsi, 0

  mov rax, [rsp + 0]
  mov rcx, 10
.loop:
  test rax, rax
  jz .end

  mov rdx, 0
  div rcx ; rax = quotient, rdx = remainder
  mov [rdi + rsi], dl

  inc rsi

  jmp .loop

.end:
  mov rax, rdi
  mov rdx, rsi

  add rsp, 8
  ret

;; rdi: u64
;; returns (rax, rdx): *[digit]
digits_fromoctlong:
  sub rsp, 8
  ;; slots
  ;; rsp + 0 = input

  mov [rsp + 0], rdi

  mov rdi, 22 ; strlen("2000000000000000000000")
  call alloc
  mov rdi, rax
  mov rsi, 0

  mov rax, [rsp + 0]
.loop:
  test rax, rax
  jz .end

  mov rdx, rax
  and dl, 0x7
  shr rax, 3

  mov [rdi + rsi], dl

  inc rsi

  jmp .loop

.end:
  mov rax, rdi
  mov rdx, rsi

  add rsp, 8
  ret

;; rdi: digit zx to 64 = closure
;; (rsi, rdx): *const [digit] = digits
;; returns (rax, rdx): *[digit]
lambda_a:
  sub rsp, 8 + 16
  ;; slots
  ;; rsp + 8 = digits
  ;; rsp + 0 = closure

  ; save args
  mov [rsp + 0], rdi
  mov [rsp + 8 + 0], rsi
  mov [rsp + 8 + 8], rdx

  ; allocate longer buffer
  lea rdi, [rdx + 1]
  call alloc
  mov rcx, [rsp + 8 + 8] ; load old size
  lea rdx, [rcx + 1] ; save new size

  ; fill in extra digit from closure
  mov dil, [rsp + 0]
  mov [rax], dil

  ; copy in the rest of the digits
  mov rsi, [rsp + 8 + 0]
  lea rdi, [rax + 1]
  rep movsb

  add rsp, 8 + 16
  ret

;; rdi: u64 = closure
;; (rsi, rdx): *const [digit] = digits
;; returns (rax, rdx): *[digit] = new digits
lambda_mula:
  sub rsp, 8
  ;; slots
  ;; rsp + 0 = closure

  mov [rsp + 0], rdi

  ; convert digits to u64
  mov rdi, rsi
  mov rsi, rdx
  call digits_tolong

  ; multiply by closure
  mul QWORD [rsp + 0]

  ; back to digits, tail call
  add rsp, 8
  mov rdi, rax
  jmp digits_fromlong

;; rdi: u64 = closure
;; (rsi, rdx): *const [digit] = digits
;; returns (rax, rdx): *[digit] = new digits
lambda_diva:
  sub rsp, 8
  ;; slots
  ;; rsp + 0 = closure

  mov [rsp + 0], rdi

  ; convert digits to u64
  mov rdi, rsi
  mov rsi, rdx
  call digits_tolong

  ; divide by closure
  mov rdx, 0
  div QWORD [rsp + 0]

  ; back to digits, tail call
  add rsp, 8
  mov rdi, rax

  jmp digits_fromlong

;; rdi: [digit; 8] = closure ([0] = from, [1] = to, [2..8] = padding)
;; (rsi, rdx): *const [digit] = digits
;; returns (rax, rdx): *[digit] = new digits
lambda_atob:
  ; special case - if closure says from zero, and there's no digits, that turns into an append of the digit
  test rdi, 0x00000000000000ff
  jnz .notSpecial
  test rdx, rdx
  jnz .notSpecial

  shr rdi, 8
  jmp lambda_a

.notSpecial:
  sub rsp, 8 + 16
  ;; slots
  ;; rsp + 8 = digits
  ;; rsp + 0 = closure

  ; save args
  mov [rsp + 0], rdi
  mov [rsp + 8 + 0], rsi
  mov [rsp + 8 + 8], rdx

  ; allocate buffer
  mov rdi, rdx
  call alloc
  mov rdx, [rsp + 8 + 8]

  ; copy with replacement
  mov rcx, 0 ; copied length
  mov rsi, [rsp + 8 + 0] ; rsi = source
  movzx di, BYTE [rsp + 0 + 1] ; dil = replace to

.loop:
  cmp rcx, rdx
  jae .end

  mov r8b, [rsi + rcx]
  cmp r8b, [rsp + 0 + 0]
  cmove r8w, di
  mov [rax + rcx], r8b

  inc rcx

  jmp .loop

.end:
  add rsp, 8 + 16
  ret

;; rdi: void
;; (rsi, rdx): *const [digit] = digits
;; returns (rax, rdx): *[digit]
lambda_oct:
  mov rdi, rsi
  mov rsi, rdx
  call digits_tolong
  mov rdi, rax
  jmp digits_fromoctlong

;; rdi: void
;; (rsi, rdx): *const [digit] = digits
;; returns (rax, rdx): *[digit]
lambda_bksp:
  ; edge case - if digits is empty, does nothing
  test rdx, rdx
  jnz .notEmpty

  mov rax, 0
  ret

.notEmpty:
  sub rsp, 16
  ;; slots
  ;; rsp + 0 = digits

  ; save args
  mov [rsp + 0 + 0], rsi
  mov [rsp + 0 + 8], rdx

  ; allocate buffer
  lea rdi, [rdx - 1]
  call alloc
  mov rdx, [rsp + 0 + 8]
  dec rdx

  ; copy
  mov rcx, rdx
  mov rsi, [rsp + 0 + 0]
  inc rsi
  mov rdi, rax
  rep movsb

  add rsp, 16
  ret
