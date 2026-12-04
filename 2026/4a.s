extern exit, mmap, putlong, newline

section .text

%define currChar r12
%define endOfFile r13
%define total r14
%define length r15
%define instLength rbx

global _start:function
_start:
  mov rdi, [rsp + 16]
  call mmap

  sub rsp, 16 * 2
  ;; slots
  ;; rsp + 16 = accumulator: [u8; 16]
  ;; rsp + 0 = buffer: [u8; 16]

  mov currChar, rax
  lea endOfFile, [rax + rdx]

  ; for each line
  mov total, 0
.loop:

  ; clear the buffer
  mov QWORD [rsp + 0 + 0], 0
  mov QWORD [rsp + 0 + 8], 0
  mov length, 0

  ; copy and transform it into the buffer
  ; r = 0x01
  ; o = 0x02
  ; y = 0x04
  ; g = 0x08
  ; b = 0x10
  ; v = 0x20
  ; ? = 0x00
.copyLoop:
  mov al, [currChar]
  mov dl, 0x00
  cmp al, '?'
  cmove si, dx
  mov dl, 0x01
  cmp al, 'r'
  cmove si, dx
  mov dl, 0x02
  cmp al, 'o'
  cmove si, dx
  mov dl, 0x04
  cmp al, 'y'
  cmove si, dx
  mov dl, 0x08
  cmp al, 'g'
  cmove si, dx
  mov dl, 0x10
  cmp al, 'b'
  cmove si, dx
  mov dl, 0x20
  cmp al, 'v'
  cmove si, dx

  mov [rsp + length], sil

  inc currChar
  inc length

  cmp BYTE [currChar], 0xa
  jne .copyLoop

  ; for each candidate shorter length (we known length = sequence always works)
  mov instLength, 1
.tryLoop:

  ; clear the accumulator
  mov QWORD [rsp + 16 + 0], 0
  mov QWORD [rsp + 16 + 8], 0

  ; bitwise-or instLength-long chunks of the buffer into the accumulator
  mov rcx, 0
  mov rdx, 0
.accumulateLoop:

  mov al, [rsp + 0 + rdx]
  or [rsp + 16 + rcx], al

  inc rcx
  inc rdx
  mov rax, 0
  cmp rcx, instLength
  cmove rcx, rax

  cmp rdx, length
  jb .accumulateLoop

  ; if all bytes in the accumulator have at most 1 bit set, this length is workable
  mov rcx, 0
.checkLoop:

  mov al, [rsp + 16 + rcx]
  movzx ax, al
  popcnt ax, ax
  cmp ax, 1
  ja .continueTryLoop

  inc rcx

  cmp rcx, instLength
  jb .checkLoop

  jmp .breakTryLoop

.continueTryLoop:
  inc instLength

  cmp instLength, length
  jb .tryLoop
.breakTryLoop:

  add total, instLength

  inc currChar

  cmp currChar, endOfFile
  jb .loop

  mov rdi, total
  call putlong
  call newline

  mov dil, 0
  call exit
