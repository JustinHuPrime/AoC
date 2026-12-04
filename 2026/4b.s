extern exit, mmap, putlong, newline, countc, alloc

section .text

%define currChar r12
%define endOfFile r13
%define length r15
%define instLength r14
%define buffer rbp
%define accumulator rbx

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

  ; calculate the length (ignoring newlines)
  mov length, endOfFile
  sub length, currChar
  mov rdi, currChar
  mov rsi, endOfFile
  mov dl, 0xa
  call countc
  sub length, rax

  ; allocate buffer and accumulator
  mov rdi, length
  call alloc
  mov buffer, rax
  mov rdi, length
  call alloc
  mov accumulator, rax

  ; copy and transform into the buffer
  mov rcx, 0
.copyLoop:

  mov al, [currChar]
  cmp al, 0xa
  je .continueCopyLoop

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

  mov [buffer + rcx], sil
  inc rcx

.continueCopyLoop:
  inc currChar

  cmp currChar, endOfFile
  jb .copyLoop

  ; for each candidate shorter length
  mov instLength, 1
.tryLoop:

  ; clear the accumulator
  mov al, 0
  mov rcx, length
  mov rdi, accumulator
  rep stosb

  ; bitwise-or instLength-long chunks of the buffer into the accumulator
  mov rcx, 0
  mov rdx, 0
.accumulateLoop:

  mov al, [buffer + rdx]
  or [accumulator + rcx], al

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

  mov al, [accumulator + rcx]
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

  mov rdi, instLength
  call putlong
  call newline

  mov dil, 0
  call exit
