extern exit, mmap, putlong, newline, findnl, alloc

section .text

%define currChar r12
%define endOfFile r13
%define size r14
%define map r15
%define accumulator r12

global _start:function
_start:
  mov rdi, [rsp + 16]
  call mmap

  mov currChar, rax
  lea endOfFile, [rax + rdx]

  ; size and allocate map
  mov rdi, currChar
  call findnl
  sub rax, rdi
  mov size, rax
  mul rax
  mov rdi, rax
  call alloc
  mov map, rax

  ; read map
  mov rdi, map
.readLoop:

.readLineLoop:

  mov al, 0
  mov dl, 1
  cmp BYTE [currChar], '#'
  cmove ax, dx

  mov [rdi], al

  inc rdi
  inc currChar

  cmp BYTE [currChar], 0xa
  jne .readLineLoop

  inc currChar

  cmp currChar, endOfFile
  jb .readLoop

  ; count squares
  mov accumulator, 0

  ;; rdi = x1, rsi = y1
  mov rsi, 0
.countLoop:

  mov rdi, 0
.countLineLoop:

  mov rax, rsi
  mul size
  add rax, rdi ; rax = current cell
  cmp BYTE [map + rax], 0
  je .continueCountLineLoop

  ; this cell could be the upper left (before rotation) corner, try all squares
  mov r8, 1 ;; r8 = number of squares right (of the upper right unrotated corner)
.tryRightLoop:
  mov rax, r8
  add rax, rdi
  cmp rax, size
  jge .tryRightLoopEnd

  mov r9, 0 ;; r9 = number of squares down (of the upper right unrotated corner)
.trySquareLoop:
  mov rax, r9
  add rax, rsi
  cmp rax, size
  jge .trySquareLoopEnd

  ; check the other three corners

  ; upper right
  mov rax, rsi
  add rax, r9
  mul size
  add rax, rdi
  add rax, r8
  cmp BYTE [map + rax], 0
  je .continueTrySquareLoop

  ; lower left - down by r8, left by r9, must remain in bounds
  mov rax, rsi
  add rax, r8
  cmp rax, size
  jge .continueTrySquareLoop
  mul size
  mov rdx, rdi
  sub rdx, r9
  cmp rdx, 0
  jl .continueTrySquareLoop
  add rax, rdx
  cmp BYTE [map + rax], 0
  je .continueTrySquareLoop

  ; lower right - down by r8 and r9, right by r8, left by r9, must remain in bounds
  mov rax, rsi
  add rax, r8
  add rax, r9
  cmp rax, size
  jge .continueTrySquareLoop
  mul size
  mov rdx, rdi
  add rdx, r8
  sub rdx, r9
  cmp rdx, 0
  jl .continueTrySquareLoop
  cmp rdx, size
  jge .continueTrySquareLoop
  add rax, rdx
  cmp BYTE [map + rax], 0
  je .continueTrySquareLoop

  inc accumulator

.continueTrySquareLoop:

  inc r9

  jmp .trySquareLoop
.trySquareLoopEnd:

  inc r8

  jmp .tryRightLoop
.tryRightLoopEnd:


.continueCountLineLoop:

  inc rdi

  cmp rdi, size
  jl .countLineLoop

  inc rsi

  cmp rsi, size
  jl .countLoop

  mov rdi, accumulator
  call putlong
  call newline

  mov dil, 0
  call exit
