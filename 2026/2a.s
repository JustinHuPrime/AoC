extern exit, mmap, putlong, newline

section .text

%define currChar r12
%define endOfFile r13
%define accumulator r14
%define currPos r15

global _start:function
_start:
  mov rdi, [rsp + 16]
  call mmap

  mov currChar, rax

  mov accumulator, 0
  mov currPos, 0

.loop:

  ; read the next instruction
  mov al, [currChar]

  ; convert it, where r = 0, o = 1, etc.
  cmp al, 'r'
  jne .notR
  mov rax, 0
  jmp .convertEnd
.notR:
  cmp al, 'o'
  jne .notO
  mov rax, 1
  jmp .convertEnd
.notO:
  cmp al, 'y'
  jne .notY
  mov rax, 2
  jmp .convertEnd
.notY:
  cmp al, 'g'
  jne .notG
  mov rax, 3
  jmp .convertEnd
.notG:
  cmp al, 'b'
  jne .notB
  mov rax, 4
  jmp .convertEnd
.notB:
  ; assume it's 'v'
  mov rax, 5
.convertEnd:


  ; number of steps needed = rax - currPos under modulo of 6
  mov rdx, rax
  sub rdx, currPos
  mov currPos, rax ; and update the position to the target

  ; if rdx <= 0, add 6
  lea rax, [rdx + 6]
  cmp rdx, 0
  cmovle rdx, rax

  ; add to accumulator
  add accumulator, rdx

  inc currChar

  cmp BYTE [currChar], 0xa
  jne .loop

  mov rdi, accumulator
  call putlong
  call newline

  mov dil, 0
  call exit
