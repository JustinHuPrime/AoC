extern exit, mmap, findnl, atol, putlong, newline, alloc, qsortby_T

section .text

%define currChar r12
%define endOfFile r13
%define counts r14

global _start:function
_start:
  mov rdi, [rsp + 16]
  call mmap

  mov currChar, rax
  lea endOfFile, [rax + rdx]

  ; allocate counts
  ;; counts = [(u64, u64); 1000]
  ;; where counts[n].0 = n
  mov rdi, 1000 * 8 * 2
  call alloc
  mov counts, rax

  ; initialize
  mov rdi, 0
.fillLoop:

  mov rax, rdi
  shl rax, 4
  mov [counts + rax], rdi

  inc rdi

  cmp rdi, 1000
  jb .fillLoop

  ; parse
.parseLoop:
  ; find the newline
  mov rdi, currChar
  call findnl

  ; parse the number
  mov rdi, currChar
  mov rsi, rax
  lea currChar, [rax + 1]
  call atol

  ; increment that number's slot
  shl rax, 4
  inc QWORD [counts + rax + 8]

  cmp currChar, endOfFile
  jb .parseLoop

  mov rdi, counts
  lea rsi, [counts + 1000 * 8 * 2]
  mov rdx, compare
  mov rcx, 16
  call qsortby_T

  ; skip the zeroes
  mov rdi, counts

.skipZeroesLoop:
  cmp QWORD [rdi + 8], 0
  jne .skipZeroesLoopEnd

  add rdi, 16
  
  jmp .skipZeroesLoop
.skipZeroesLoopEnd:

  mov rax, [rdi + 0 * 8 * 2 + 0]
  mul rax, [rdi + 1 * 8 * 2 + 0]
  mul rax, [rdi + 2 * 8 * 2 + 0]

  mov rdi, rax
  call putlong
  call newline

  mov dil, 0
  call exit

;; rdi = *(u64, u64)
;; rsi = *(u64, u64)
;; returns -ve if rdi sorts before rsi
;;           0 if rdi sorts equal to rsi
;;         +ve if rdi sorts after rsi
compare:
  mov rdi, [rdi + 8] ; rdi = rdi->0
  mov rsi, [rsi + 8] ; rsi = rsi->0
  sub rdi, rsi
  mov rax, rdi
  ret
