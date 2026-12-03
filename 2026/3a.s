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

  ; this cell could be the upper left corner, try all squares
  mov rcx, 1 ;; rcx = size of square
.trySquareLoop:
  mov rax, rcx
  add rax, rdi
  cmp rax, size
  jae .trySquareLoopEnd
  mov rax, rcx
  add rax, rsi
  cmp rax, size
  jae .trySquareLoopEnd

  ; check the other three corners

  mov rax, rsi
  mul size
  add rax, rdi
  add rax, rcx
  cmp BYTE [map + rax], 0
  je .continueTrySquareLoop

  mov rax, rsi
  add rax, rcx
  mul size
  add rax, rdi
  cmp BYTE [map + rax], 0
  je .continueTrySquareLoop

  mov rax, rsi
  add rax, rcx
  mul size
  add rax, rdi
  add rax, rcx
  cmp BYTE [map + rax], 0
  je .continueTrySquareLoop

  inc accumulator

.continueTrySquareLoop:

  inc rcx

  jmp .trySquareLoop
.trySquareLoopEnd:

.continueCountLineLoop:

  inc rdi

  cmp rdi, size
  jb .countLineLoop

  inc rsi

  cmp rsi, size
  jb .countLoop

  mov rdi, accumulator
  call putlong
  call newline

  mov dil, 0
  call exit
