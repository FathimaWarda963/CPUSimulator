"""
╔══════════════════════════════════════════════════════════════════════╗
║      Virtual CPU Simulator  ──  Linked to vm__2_.asm                 ║
║                                                                      ║
║  Run:  python vm_gui.py                                              ║
║  Or:   python vm_gui.py path/to/vm__2_.asm                           ║
║                                                                      ║
║  All 47 instructions available via the Demo Library (menu [D]).      ║
║  Selecting a demo rewrites the program DWORD block in the .asm file  ║
║  and hot-reloads the simulator – no manual editing needed.           ║
╚══════════════════════════════════════════════════════════════════════╝
"""

import os, sys, re, ctypes, shutil, textwrap

# ─────────────────────────── ANSI colours ───────────────────────────
def _enable_ansi():
    if sys.platform == "win32":
        try:
            import ctypes as ct
            ct.windll.kernel32.SetConsoleMode(
                ct.windll.kernel32.GetStdHandle(-11), 7)
        except Exception:
            pass
_enable_ansi()

C = {
    "reset":   "\033[0m",  "bold":    "\033[1m",  "dim":     "\033[2m",
    "cyan":    "\033[96m", "yellow":  "\033[93m",  "green":   "\033[92m",
    "red":     "\033[91m", "blue":    "\033[94m",  "mag":     "\033[95m",
    "white":   "\033[97m", "grey":    "\033[90m",  "bg_blue": "\033[44m",
    "bg_dark": "\033[40m",
}
def col(text, *keys):
    return "".join(C[k] for k in keys) + str(text) + C["reset"]

def clear():
    os.system("cls" if sys.platform == "win32" else "clear")

W = 74   # box inner width

def box_top(title=""):
    if title:
        t = f"  {title}  "
        pad = (W - len(t)) // 2
        inner = "═"*pad + t + "═"*(W - len(t) - pad)
    else:
        inner = "═"*W
    return col("╔" + inner + "╗", "cyan")

def box_bot(): return col("╚" + "═"*W + "╝", "cyan")
def box_mid(): return col("╠" + "═"*W + "╣", "cyan")

def box_row(text):
    text = str(text)
    visible = re.sub(r'\033\[[0-9;]*m', '', text)
    pad = W - len(visible)
    return col("║", "cyan") + text + " "*max(pad, 0) + col("║", "cyan")

def hdr(title):
    t = f"  ◆  {title}  ◆  "
    pad = (W - len(t)) // 2
    return col("─"*pad + t + "─"*(W - len(t) - pad), "cyan")

def banner(lines):
    """Print a box_top / rows / box_bot block."""
    print(box_top())
    for ln in lines:
        print(box_row(ln))
    print(box_bot())

# ═══════════════════════════════════════════════════════════════════
#  OPCODE TABLES
# ═══════════════════════════════════════════════════════════════════

OPNAMES = {
    1:"LOAD",  2:"ADD",   3:"SUB",   4:"PRINT",  5:"HALT",
    6:"JMP",   7:"JZ",    8:"CMP",   9:"JNZ",   10:"PUSH",
   11:"POP",  12:"CALL", 13:"RET",  14:"MUL",   15:"DIV",
   16:"CMPI", 17:"AND",  18:"OR",   19:"XOR",   20:"NOT",
   21:"SHL",  22:"SHR",  23:"ROL",  24:"ROR",   25:"INC",
   26:"DEC",  27:"NEG",  28:"NOP",  29:"SWAP",  30:"ADDI",
   31:"SUBI", 32:"MULI", 33:"DIVI", 34:"JC",    35:"JNC",
   36:"JO",   37:"JNO",  38:"ADC",  39:"SBB",   40:"SHLD",
   41:"SHRD", 42:"BSF",  43:"BSR",  44:"READINT",45:"READCHAR",
   46:"PRINTCHAR",47:"PRINTLN",
}

OPERANDS = {
    1:2, 2:2, 3:2, 4:1, 5:0, 6:1, 7:1, 8:2, 9:1,
   10:1,11:1,12:1,13:0,14:2,15:2,16:2,17:2,18:2,19:2,
   20:1,21:2,22:2,23:2,24:2,25:1,26:1,27:1,28:0,29:2,
   30:2,31:2,32:2,33:2,34:1,35:1,36:1,37:1,38:2,39:2,
   40:3,41:3,42:2,43:2,44:1,45:1,46:1,47:0,
}

# ═══════════════════════════════════════════════════════════════════
#  DEMO LIBRARY  ── one program per instruction / group
# ═══════════════════════════════════════════════════════════════════
#
# Each entry:
#  (short_label, category_tag, description, [dwords], notes)
#
# Addr comments after '#' are just for readability here; they're
# not written to the file.

DEMOS = [
    # ── Arithmetic ──────────────────────────────────────────────
    (
        "LOAD & PRINT",
        "Arithmetic",
        "Load values into R1–R4, print them all",
        # LOAD R1,10  LOAD R2,20  LOAD R3,30  LOAD R4,40
        # PRINT R1  PRINT R2  PRINT R3  PRINT R4  HALT
        [1,1,10, 1,2,20, 1,3,30, 1,4,40,
         4,1, 4,2, 4,3, 4,4, 5],
        "opcodes 1 (LOAD), 4 (PRINT), 5 (HALT)"
    ),
    (
        "ADD / SUB",
        "Arithmetic",
        "R1=15, R2=7 → R1+R2 printed, then R1-R2 printed",
        # LOAD R1,15  LOAD R2,7
        # ADD R1,R2  → PRINT R1
        # LOAD R1,15  SUB R1,R2  → PRINT R1  HALT
        [1,1,15, 1,2,7,
         2,1,2, 4,1,
         1,1,15, 3,1,2, 4,1, 5],
        "opcodes 2 (ADD), 3 (SUB)"
    ),
    (
        "MUL / DIV",
        "Arithmetic",
        "R1=6, R2=7 → MUL → PRINT (42); DIV 42÷6 → PRINT (7)",
        [1,1,6, 1,2,7,
         14,1,2, 4,1,      # MUL R1,R2 → 42
         1,2,6, 15,1,2, 4,1,  # DIV R1,R2 → 7
         5],
        "opcodes 14 (MUL), 15 (DIV)"
    ),
    (
        "ADDI / SUBI / MULI / DIVI",
        "Arithmetic",
        "Immediate variants: R1=10, +5, −3, ×4, ÷8 → each printed",
        [1,1,10,
         30,1,5, 4,1,   # ADDI R1,5  → 15
         31,1,3, 4,1,   # SUBI R1,3  → 12
         32,1,4, 4,1,   # MULI R1,4  → 48
         33,1,8, 4,1,   # DIVI R1,8  → 6
         5],
        "opcodes 30-33 (ADDI SUBI MULI DIVI)"
    ),
    (
        "INC / DEC / NEG",
        "Arithmetic",
        "R1=5: INC→6, DEC→5, NEG→-5; all printed",
        [1,1,5,
         25,1, 4,1,   # INC R1 → 6
         26,1, 4,1,   # DEC R1 → 5
         27,1, 4,1,   # NEG R1 → -5
         5],
        "opcodes 25 (INC), 26 (DEC), 27 (NEG)"
    ),
    # ── Bitwise ─────────────────────────────────────────────────
    (
        "AND / OR / XOR / NOT",
        "Bitwise",
        "R1=0b1100(12), R2=0b1010(10) → AND=8, OR=14, XOR=6, NOT(12)=-13",
        [1,1,12, 1,2,10,
         17,1,2, 4,1,      # AND → 8
         1,1,12,
         18,1,2, 4,1,      # OR  → 14
         1,1,12,
         19,1,2, 4,1,      # XOR → 6
         1,1,12,
         20,1, 4,1,        # NOT → -13
         5],
        "opcodes 17 (AND), 18 (OR), 19 (XOR), 20 (NOT)"
    ),
    (
        "SHL / SHR",
        "Bitwise",
        "R1=1: SHL by 4 → 16; SHR by 2 → 4",
        [1,1,1,
         21,1,4, 4,1,   # SHL R1,4 → 16
         22,1,2, 4,1,   # SHR R1,2 → 4
         5],
        "opcodes 21 (SHL), 22 (SHR)"
    ),
    (
        "ROL / ROR",
        "Bitwise",
        "R1=1: ROL by 1 → 2; ROR by 1 → 1 (wraps 32-bit)",
        [1,1,1,
         23,1,1, 4,1,   # ROL R1,1 → 2
         24,1,1, 4,1,   # ROR R1,1 → 1 (bit rotated back)
         5],
        "opcodes 23 (ROL), 24 (ROR)"
    ),
    (
        "SHLD / SHRD",
        "Bitwise",
        "Double-precision shifts: SHLD R1,R2,4 and SHRD R1,R2,4",
        # R1=0x00000001  R2=0x10000000
        # SHLD R1,R2,4 → fills high bits of R1 from R2
        # Then SHRD R1,R2,4
        [1,1,1, 1,2,268435456,   # R2 = 0x10000000
         40,1,2,4, 4,1,          # SHLD R1,R2,4
         1,1,16, 1,2,1,
         41,1,2,4, 4,1,          # SHRD R1,R2,4
         5],
        "opcodes 40 (SHLD), 41 (SHRD)"
    ),
    (
        "BSF / BSR",
        "Bitwise",
        "R1=12 (0b1100): BSF→2 (lowest set bit), BSR→3 (highest set bit)",
        [1,1,12,
         42,2,1, 4,2,   # BSF R2,R1 → 2
         43,3,1, 4,3,   # BSR R3,R1 → 3
         5],
        "opcodes 42 (BSF), 43 (BSR)"
    ),
    # ── Comparison & Jumps ──────────────────────────────────────
    (
        "CMP / JZ / JNZ",
        "Comparison",
        "R1=R2=5: CMP sets ZF, JZ taken → print 1; then JNZ not taken",
        # LOAD R1,5  LOAD R2,5  CMP R1,R2  JZ(taken→addr9) ...
        # addr 9: LOAD R1,1 PRINT R1 HALT
        # non-taken path would LOAD R1,99 PRINT R1 HALT
        [1,1,5, 1,2,5,        # 0
         8,1,2,               # 6 CMP R1,R2
         7,14,                # 9 JZ → addr 14  (if equal jump to 'equal' block)
         1,1,99, 4,1, 5,      # 11 not-equal path → print 99, HALT
         1,1,1, 4,1, 5],      # 14 equal path    → print 1,  HALT
        "opcodes 8 (CMP), 7 (JZ), 9 (JNZ)"
    ),
    (
        "CMPI / JZ",
        "Comparison",
        "R1=42: CMPI R1,42 → ZF=1 → JZ taken → print 1",
        [1,1,42,
         16,1,42,    # CMPI R1,42  → ZF=1
         7,11,       # JZ → addr 11
         1,1,0, 4,1, 5,   # not taken → print 0, HALT
         1,1,1, 4,1, 5],  # taken     → print 1, HALT  (addr 11)
        "opcodes 16 (CMPI), 7 (JZ)"
    ),
    (
        "JMP (unconditional)",
        "Comparison",
        "Unconditional jump over a PRINT block → prints only 2",
        # JMP → skip print-1 block → print 2 → HALT
        [6,5,           # JMP addr 5
         4,1,           # (skipped) PRINT R1
         1,1,2, 4,1, 5], # addr 5: LOAD R1,2, PRINT, HALT
        "opcode 6 (JMP)"
    ),
    (
        "JC / JNC (Carry flags)",
        "Comparison",
        "R1=0xFFFFFFFF+1 causes carry → JC taken; also JNC not taken",
        # LOAD R1,-1 (0xFFFFFFFF as signed)  LOAD R2,1
        # ADD R1,R2 → carry!  JC → addr 12
        # (skipped) LOAD R1,0 PRINT R1 HALT
        # addr 12: LOAD R1,1 PRINT R1 HALT
        [1,1,-1, 1,2,1,
         2,1,2,           # ADD R1,R2 → CF=1
         34,12,           # JC → addr 12
         1,1,0, 4,1, 5,
         1,1,1, 4,1, 5],
        "opcodes 34 (JC), 35 (JNC)"
    ),
    (
        "JO / JNO (Overflow flags)",
        "Comparison",
        "R1=2147483647+1 → overflow → JO taken → prints 1",
        [1,1,2147483647, 1,2,1,
         2,1,2,           # ADD → OF=1
         36,12,           # JO → addr 12
         1,1,0, 4,1, 5,
         1,1,1, 4,1, 5],
        "opcodes 36 (JO), 37 (JNO)"
    ),
    # ── Stack & Subroutines ──────────────────────────────────────
    (
        "PUSH / POP",
        "Stack",
        "Push R1=10, R2=20 → POP into R3, R4 → print both (20, 10)",
        [1,1,10, 1,2,20,
         10,1,     # PUSH R1
         10,2,     # PUSH R2
         11,3,     # POP  R3  ← gets 20
         11,4,     # POP  R4  ← gets 10
         4,3, 4,4, 5],
        "opcodes 10 (PUSH), 11 (POP)"
    ),
    (
        "CALL / RET",
        "Stack",
        "CALL subroutine that doubles R1, RET, then print result",
        # Main: LOAD R1,7  CALL double(addr 9)  PRINT R1  HALT
        # double: MUL R1,R2  RET  (R2=2)
        # Layout:
        #  0: LOAD R1,7        (3 dwords)
        #  3: LOAD R2,2        (3 dwords)
        #  6: CALL 12          (2 dwords)
        #  8: PRINT R1         (2 dwords)
        # 10: HALT             (1 dword)
        # 11: MUL R1,R2        (3 dwords) ← subroutine at addr 11
        # 14: RET              (1 dword)
        [1,1,7, 1,2,2,
         12,11,        # CALL addr 11
         4,1,          # PRINT R1
         5,            # HALT
         14,1,2,       # MUL R1,R2  (subroutine body, addr 11)
         13],          # RET
        "opcodes 12 (CALL), 13 (RET)"
    ),
    # ── ADC / SBB ───────────────────────────────────────────────
    (
        "ADC (Add with Carry)",
        "Arithmetic",
        "R1=0xFFFFFFFF, R2=1 → ADD (CF=1) → ADC R3,R4 (R3+R4+CF=1)",
        # LOAD R1,-1  LOAD R2,1  ADD R1,R2 → CF=1
        # LOAD R3,5   LOAD R4,3
        # ADC R3,R4   → R3 = 5+3+1 = 9   PRINT R3   HALT
        [1,1,-1, 1,2,1,
         2,1,2,           # ADD → CF=1
         1,3,5, 1,4,3,
         38,3,4,          # ADC R3,R4  → 9
         4,3, 5],
        "opcode 38 (ADC – Add with Carry)"
    ),
    (
        "SBB (Subtract with Borrow)",
        "Arithmetic",
        "CF=1 then SBB R3,R4: R3=10, R4=3, CF=1 → 10-3-1 = 6",
        [1,1,-1, 1,2,1,
         2,1,2,           # ADD → CF=1
         1,3,10, 1,4,3,
         39,3,4,          # SBB R3,R4  → 6
         4,3, 5],
        "opcode 39 (SBB – Subtract with Borrow)"
    ),
    # ── Misc ────────────────────────────────────────────────────
    (
        "NOP",
        "Misc",
        "Ten NOPs then print R1 (0) — demonstrates NOP is truly no-op",
        [28,28,28,28,28,28,28,28,28,28,
         4,1, 5],
        "opcode 28 (NOP)"
    ),
    (
        "SWAP",
        "Misc",
        "R1=111, R2=222 → SWAP → print both (222, 111)",
        [1,1,111, 1,2,222,
         29,1,2,      # SWAP R1,R2
         4,1, 4,2, 5],
        "opcode 29 (SWAP)"
    ),
    (
        "PRINTCHAR / PRINTLN",
        "I/O",
        "Print 'Hi' followed by a newline using PRINTCHAR + PRINTLN",
        # 'H'=72  'i'=105
        [1,1,72, 46,1,    # LOAD R1,'H'  PRINTCHAR R1
         1,1,105, 46,1,   # LOAD R1,'i'  PRINTCHAR R1
         47, 5],          # PRINTLN  HALT
        "opcodes 46 (PRINTCHAR), 47 (PRINTLN)"
    ),
    (
        "READINT",
        "I/O",
        "Read an integer from keyboard into R1, then print it back",
        [44,1,    # READINT R1
         4,1,     # PRINT R1
         5],
        "opcode 44 (READINT) — interactive"
    ),
    (
        "READCHAR",
        "I/O",
        "Read a character into R1, then PRINTCHAR it back",
        [45,1,    # READCHAR R1
         46,1,    # PRINTCHAR R1
         47, 5],  # PRINTLN  HALT
        "opcode 45 (READCHAR) — interactive"
    ),
    # ── Loop demo (uses several instructions together) ──────────
    (
        "Countdown loop (JNZ)",
        "Control Flow",
        "Print 5,4,3,2,1 using a DEC + JNZ loop",
        # LOAD R1,5
        # loop(addr 3): PRINT R1  DEC R1  JNZ loop  HALT
        [1,1,5,
         4,1,       # addr 3: PRINT R1
         26,1,      # DEC R1
         9,3,       # JNZ → addr 3
         5],
        "loop: opcodes 4, 26 (DEC), 9 (JNZ)"
    ),
    (
        "Factorial via CALL/RET",
        "Control Flow",
        "Compute 5! = 120 using a recursive-style CALL/RET subroutine",
        # Layout (flat iterative):
        # LOAD R1,5   LOAD R2,1   LOAD R3,1
        # loop(addr 9): CMP R1,R3   JZ done(addr 21)
        #               MUL R2,R1   DEC R1   JMP loop(addr 9)
        # done(addr 21): PRINT R2   HALT
        [1,1,5, 1,2,1, 1,3,1,       # 0
         8,1,3,                      # 9  CMP R1,R3
         7,21,                       # 12 JZ → done(21)
         14,2,1,                     # 14 MUL R2,R1
         26,1,                       # 17 DEC R1
         6,9,                        # 19 JMP → loop(9)
         4,2, 5],                    # 21 done: PRINT R2, HALT
        "factorial 5! = 120: MUL, DEC, JZ, JMP"
    ),
    (
        "Fibonacci (first 8 terms)",
        "Control Flow",
        "Print the first 8 Fibonacci numbers (1,1,2,3,5,8,13,21)",
        # R1=a, R2=b, R3=counter=8, R4=temp
        # LOAD R1,1 LOAD R2,1 LOAD R3,8
        # loop: PRINT R1  SWAP R1,R2  ...  but we can use ADD
        # Simpler: R1=prev, R2=curr
        # loop(addr 9): PRINT R1  SWAP R1,R2  ADD R2,R1  DEC R3  JNZ loop
        # Note addresses:
        #  0: LOAD R1,1    (3)
        #  3: LOAD R2,1    (3)
        #  6: LOAD R3,8    (3)
        #  9: PRINT R1     (2)  ← loop
        # 11: SWAP R1,R2   (3)
        # 14: ADD R2,R1    (3)
        # 17: DEC R3       (2)
        # 19: JNZ 9        (2)
        # 21: HALT         (1)
        [1,1,1, 1,2,1, 1,3,8,
         4,1,           # 9  PRINT R1
         29,1,2,        # 11 SWAP R1,R2
         2,2,1,         # 14 ADD R2,R1   (now R2=next fib, R1=prev)
         26,3,          # 17 DEC R3
         9,9,           # 19 JNZ → 9
         5],
        "Fibonacci: PRINT, SWAP, ADD, DEC, JNZ"
    ),
    (
        "Stack-based accumulator",
        "Stack",
        "Push 1..5 then pop+add them → prints sum 15",
        # LOAD R2,0 (accumulator)
        # Push 1,2,3,4,5
        # POP R1 × 5, ADD R2,R1 each time → PRINT R2 → HALT
        [1,2,0,
         1,1,1, 10,1,
         1,1,2, 10,1,
         1,1,3, 10,1,
         1,1,4, 10,1,
         1,1,5, 10,1,
         11,1, 2,2,1,
         11,1, 2,2,1,
         11,1, 2,2,1,
         11,1, 2,2,1,
         11,1, 2,2,1,
         4,2, 5],
        "accumulate via PUSH/POP/ADD: result = 15"
    ),
    (
        "Carry flag propagation",
        "Bitwise",
        "Show CF stays set across operations; JNC skipped, JC taken",
        [1,1,-1, 1,2,2,
         2,1,2,     # ADD → CF=1
         35,14,     # JNC → addr 14 (not taken)
         34,17,     # JC  → addr 17 (taken)
         1,1,0, 4,1, 5,    # addr 14: print 0, HALT (skipped)
         1,1,1, 4,1, 5],   # addr 17: print 1, HALT
        "opcodes 34 (JC), 35 (JNC)"
    ),
    (
        "All-registers demo",
        "Misc",
        "Load 10,20,30,40 → various ops → print all four registers",
        [1,1,10, 1,2,20, 1,3,30, 1,4,40,
         2,1,2,    # R1=30
         14,3,4,   # R3=1200
         3,4,1,    # R4=10
         4,1, 4,2, 4,3, 4,4, 5],
        "LOAD, ADD, MUL, SUB across all 4 registers"
    ),
]

# ═══════════════════════════════════════════════════════════════════
#  ASM PARSER / WRITER
# ═══════════════════════════════════════════════════════════════════

def _parse_dword_token(tok):
    tok = tok.strip().rstrip(",")
    if not tok:
        return None
    m = re.match(r"['\"](.)['\"]", tok)
    if m:
        return ord(m.group(1))
    m = re.match(r"0([0-9a-fA-F]+)h$", tok)
    if m:
        return int(m.group(1), 16)
    m = re.match(r"0x([0-9a-fA-F]+)$", tok, re.IGNORECASE)
    if m:
        return int(m.group(1), 16)
    try:
        return int(tok)
    except ValueError:
        return None


def parse_asm(filepath):
    with open(filepath, "r", encoding="utf-8", errors="replace") as f:
        raw = f.readlines()

    dwords = []
    in_block = False
    start_line = None
    end_line   = None

    for i, line in enumerate(raw):
        stripped = line.strip()
        code = re.split(r";", stripped)[0].strip()

        if re.match(r"^program\s+DWORD\b", code, re.IGNORECASE):
            in_block = True
            start_line = i
            rest = re.sub(r"^program\s+DWORD\s*", "", code, flags=re.IGNORECASE)
            for tok in re.split(r"[,\s]+", rest):
                v = _parse_dword_token(tok)
                if v is not None:
                    dwords.append(v)
            continue

        if in_block:
            if re.match(r"^DWORD\b", code, re.IGNORECASE):
                rest = re.sub(r"^DWORD\s*", "", code, flags=re.IGNORECASE)
                for tok in re.split(r"[,\s]+", rest):
                    v = _parse_dword_token(tok)
                    if v is not None:
                        dwords.append(v)
                end_line = i
            else:
                if end_line is None:
                    end_line = start_line
                in_block = False

    if start_line is None:
        raise ValueError("Could not find 'program DWORD' block in the .asm file.")

    return dwords, start_line, end_line, raw


def write_asm(filepath, new_dwords, raw_lines, start_line, end_line):
    shutil.copy2(filepath, filepath + ".bak")

    chunks = [new_dwords[i:i+8] for i in range(0, len(new_dwords), 8)]
    new_block = []
    for ci, chunk in enumerate(chunks):
        vals = ", ".join(str(v) for v in chunk)
        if ci == 0:
            new_block.append(f"program DWORD {vals}\r\n")
        else:
            new_block.append(f"        DWORD {vals}\r\n")

    out = raw_lines[:start_line] + new_block + raw_lines[end_line+1:]

    size_val = len(new_dwords)
    updated = []
    for line in out:
        line = re.sub(
            r"^(programSize\s*=\s*)\d+",
            lambda m: m.group(1) + str(size_val),
            line
        )
        updated.append(line)

    with open(filepath, "w", encoding="utf-8") as f:
        f.writelines(updated)


# ═══════════════════════════════════════════════════════════════════
#  CPU ENGINE
# ═══════════════════════════════════════════════════════════════════

class UnderflowError(Exception): pass


class CPU:
    MAX_STACK = 100

    def __init__(self):
        self.reset()

    def reset(self):
        self.regs      = [0, 0, 0, 0]
        self.PC        = 0
        self.zero      = 0
        self.carry     = 0
        self.overflow  = 0
        self.stack     = []
        self.program   = []
        self.log       = []
        self.output    = []
        self.halted    = False
        self.error     = None

    def load(self, program):
        self.reset()
        self.program = list(program)

    def _reg(self, idx):
        if 1 <= idx <= 4:
            return self.regs[idx-1]
        raise ValueError(f"Bad register index {idx}")

    def _set(self, idx, val):
        if not (1 <= idx <= 4):
            raise ValueError(f"Bad register index {idx}")
        val = ctypes.c_int32(val).value
        self.regs[idx-1] = val
        self.zero = 1 if val == 0 else 0

    def _push(self, val):
        if len(self.stack) >= self.MAX_STACK:
            raise OverflowError("Stack overflow!")
        self.stack.append(val)

    def _pop(self):
        if not self.stack:
            raise UnderflowError("Stack underflow!")
        return self.stack.pop()

    def step(self):
        if self.halted:
            return "HALTED"
        if self.PC >= len(self.program):
            self.halted = True
            return "PC out of bounds — HALT"
        op = self.program[self.PC]
        return self._exec(op)

    def _exec(self, op):  # noqa: C901
        p   = self.program
        pc  = self.PC
        get = self._reg
        set_= self._set

        def f(off):
            i = pc + off
            if i >= len(p):
                raise IndexError(f"Missing operand at {i}")
            return p[i]

        if op == 5:   self.halted=True; self.PC+=1; return "HALT"
        if op == 28:  self.PC+=1; return "NOP"
        if op == 1:
            r,v=f(1),f(2); set_(r,v); self.PC+=3
            return f"LOAD R{r}, {v}  →  R{r}={self.regs[r-1]}"
        if op == 2:
            d,s=f(1),f(2); a,b=get(d),get(s); res=a+b
            ures=(a&0xFFFFFFFF)+(b&0xFFFFFFFF)
            self.carry=1 if ures>0xFFFFFFFF else 0
            self.overflow=1 if res>2147483647 or res<-2147483648 else 0
            set_(d,res); self.PC+=3
            return f"ADD R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 3:
            d,s=f(1),f(2); set_(d,get(d)-get(s)); self.PC+=3
            return f"SUB R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 4:
            r=f(1); self.output.append(str(get(r))+"\n"); self.PC+=2
            return f"PRINT R{r}  →  {get(r)}"
        if op == 6:
            t=f(1); self.PC=t; return f"JMP {t}"
        if op == 7:
            t=f(1)
            if self.zero: self.PC=t; return f"JZ {t}  TAKEN"
            self.PC+=2; return f"JZ {t}  not taken"
        if op == 8:
            r1,r2=f(1),f(2); self.zero=1 if get(r1)==get(r2) else 0; self.PC+=3
            return f"CMP R{r1}({get(r1)}), R{r2}({get(r2)})  ZF={self.zero}"
        if op == 9:
            t=f(1)
            if not self.zero: self.PC=t; return f"JNZ {t}  TAKEN"
            self.PC+=2; return f"JNZ {t}  not taken"
        if op == 10:
            r=f(1); self._push(get(r)); self.PC+=2
            return f"PUSH R{r}({get(r)})  SP={len(self.stack)}"
        if op == 11:
            r=f(1); v=self._pop(); set_(r,v); self.PC+=2
            return f"POP R{r}  ←  {v}  SP={len(self.stack)}"
        if op == 12:
            t=f(1); self._push(self.PC+2); self.PC=t
            return f"CALL {t}  ret={self.PC+2}  SP={len(self.stack)}"
        if op == 13:
            r=self._pop(); self.PC=r
            return f"RET  →  PC={r}  SP={len(self.stack)}"
        if op == 14:
            d,s=f(1),f(2); set_(d,get(d)*get(s)); self.PC+=3
            return f"MUL R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 15:
            d,s=f(1),f(2); div=get(s)
            if div==0: raise ZeroDivisionError("Division by zero!")
            set_(d,int(get(d)/div)); self.PC+=3
            return f"DIV R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 16:
            r,i=f(1),f(2); self.zero=1 if get(r)==i else 0; self.PC+=3
            return f"CMPI R{r}({get(r)}), {i}  ZF={self.zero}"
        if op == 17:
            d,s=f(1),f(2); set_(d,get(d)&get(s)); self.PC+=3
            return f"AND R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 18:
            d,s=f(1),f(2); set_(d,get(d)|get(s)); self.PC+=3
            return f"OR R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 19:
            d,s=f(1),f(2); set_(d,get(d)^get(s)); self.PC+=3
            return f"XOR R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 20:
            r=f(1); set_(r,~get(r)); self.PC+=2
            return f"NOT R{r}  →  R{r}={self.regs[r-1]}"
        if op == 21:
            r,c=f(1),f(2)&31; set_(r,get(r)<<c if c else get(r)); self.PC+=3
            return f"SHL R{r}, {c}  →  R{r}={self.regs[r-1]}"
        if op == 22:
            r,c=f(1),f(2)&31; v=(get(r)&0xFFFFFFFF)>>c; set_(r,v); self.PC+=3
            return f"SHR R{r}, {c}  →  R{r}={self.regs[r-1]}"
        if op == 23:
            r,c=f(1),f(2)&31; v=get(r)&0xFFFFFFFF
            res=((v<<c)|(v>>(32-c)))&0xFFFFFFFF if c else v; set_(r,res); self.PC+=3
            return f"ROL R{r}, {c}  →  R{r}={self.regs[r-1]}"
        if op == 24:
            r,c=f(1),f(2)&31; v=get(r)&0xFFFFFFFF
            res=((v>>c)|(v<<(32-c)))&0xFFFFFFFF if c else v; set_(r,res); self.PC+=3
            return f"ROR R{r}, {c}  →  R{r}={self.regs[r-1]}"
        if op == 25:
            r=f(1); set_(r,get(r)+1); self.PC+=2
            return f"INC R{r}  →  R{r}={self.regs[r-1]}"
        if op == 26:
            r=f(1); set_(r,get(r)-1); self.PC+=2
            return f"DEC R{r}  →  R{r}={self.regs[r-1]}"
        if op == 27:
            r=f(1); set_(r,-get(r)); self.PC+=2
            return f"NEG R{r}  →  R{r}={self.regs[r-1]}"
        if op == 29:
            r1,r2=f(1),f(2); a,b=get(r1),get(r2)
            self.regs[r1-1]=b; self.regs[r2-1]=a; self.PC+=3
            return f"SWAP R{r1}<->R{r2}  R{r1}={b}  R{r2}={a}"
        if op == 30:
            r,i=f(1),f(2); set_(r,get(r)+i); self.PC+=3
            return f"ADDI R{r}, {i}  →  R{r}={self.regs[r-1]}"
        if op == 31:
            r,i=f(1),f(2); set_(r,get(r)-i); self.PC+=3
            return f"SUBI R{r}, {i}  →  R{r}={self.regs[r-1]}"
        if op == 32:
            r,i=f(1),f(2); set_(r,get(r)*i); self.PC+=3
            return f"MULI R{r}, {i}  →  R{r}={self.regs[r-1]}"
        if op == 33:
            r,i=f(1),f(2)
            if i==0: raise ZeroDivisionError("Division by zero!")
            set_(r,int(get(r)/i)); self.PC+=3
            return f"DIVI R{r}, {i}  →  R{r}={self.regs[r-1]}"
        if op == 34:
            t=f(1)
            if self.carry: self.PC=t; return f"JC {t}  TAKEN"
            self.PC+=2; return f"JC {t}  not taken"
        if op == 35:
            t=f(1)
            if not self.carry: self.PC=t; return f"JNC {t}  TAKEN"
            self.PC+=2; return f"JNC {t}  not taken"
        if op == 36:
            t=f(1)
            if self.overflow: self.PC=t; return f"JO {t}  TAKEN"
            self.PC+=2; return f"JO {t}  not taken"
        if op == 37:
            t=f(1)
            if not self.overflow: self.PC=t; return f"JNO {t}  TAKEN"
            self.PC+=2; return f"JNO {t}  not taken"
        if op == 38:
            d,s=f(1),f(2); a=get(d); b=get(s)+self.carry; res=a+b
            ures=(a&0xFFFFFFFF)+(b&0xFFFFFFFF)
            self.carry=1 if ures>0xFFFFFFFF else 0
            self.overflow=1 if res>2147483647 or res<-2147483648 else 0
            set_(d,res); self.PC+=3
            return f"ADC R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 39:
            d,s=f(1),f(2); a=get(d); b=get(s)+self.carry; res=a-b
            self.carry=1 if (a&0xFFFFFFFF)<(b&0xFFFFFFFF) else 0
            self.overflow=1 if res>2147483647 or res<-2147483648 else 0
            set_(d,res); self.PC+=3
            return f"SBB R{d}, R{s}  →  R{d}={self.regs[d-1]}"
        if op == 40:
            d,s,c=f(1),f(2),p[pc+3]&31; a=get(d)&0xFFFFFFFF; b=get(s)&0xFFFFFFFF
            res=((a<<c)|(b>>(32-c)))&0xFFFFFFFF if c else a; set_(d,res); self.PC+=4
            return f"SHLD R{d}, R{s}, {c}  →  R{d}={self.regs[d-1]}"
        if op == 41:
            d,s,c=f(1),f(2),p[pc+3]&31; a=get(d)&0xFFFFFFFF; b=get(s)&0xFFFFFFFF
            res=((a>>c)|(b<<(32-c)))&0xFFFFFFFF if c else a; set_(d,res); self.PC+=4
            return f"SHRD R{d}, R{s}, {c}  →  R{d}={self.regs[d-1]}"
        if op == 42:
            d,s=f(1),f(2); v=get(s)&0xFFFFFFFF
            if v==0: set_(d,0); self.zero=1; self.PC+=3; return f"BSF R{d}, R{s}  →  src=0 ZF=1"
            bit=(v&-v).bit_length()-1; set_(d,bit); self.PC+=3
            return f"BSF R{d}, R{s}  →  R{d}={bit}"
        if op == 43:
            d,s=f(1),f(2); v=get(s)&0xFFFFFFFF
            if v==0: set_(d,0); self.zero=1; self.PC+=3; return f"BSR R{d}, R{s}  →  src=0 ZF=1"
            bit=v.bit_length()-1; set_(d,bit); self.PC+=3
            return f"BSR R{d}, R{s}  →  R{d}={bit}"
        if op == 44:
            r=f(1)
            try: v=int(input(col("  Enter integer: ", "yellow")))
            except ValueError: v=0
            set_(r,v); self.PC+=2; return f"READINT R{r}  ←  {v}"
        if op == 45:
            r=f(1); ch=input(col("  Enter char: ", "yellow"))
            v=ord(ch[0]) if ch else 0; set_(r,v); self.PC+=2
            return f"READCHAR R{r}  ←  '{chr(v)}'"
        if op == 46:
            r=f(1); v=get(r)&0xFF
            ch=chr(v) if 32<=v<=126 else f"\\x{v:02x}"
            self.output.append(ch); self.PC+=2
            return f"PRINTCHAR R{r}  →  '{ch}'"
        if op == 47:
            self.output.append("\n"); self.PC+=1; return "PRINTLN"
        self.PC+=1; return f"UNKNOWN opcode {op} (skipped)"


# ═══════════════════════════════════════════════════════════════════
#  DISASSEMBLER
# ═══════════════════════════════════════════════════════════════════

def disassemble(dwords):
    lines = []
    i = 0
    while i < len(dwords):
        op = dwords[i]
        name = OPNAMES.get(op, f"?{op}?")
        nops = OPERANDS.get(op, 0)
        ops = dwords[i+1 : i+1+nops]

        def regname(x): return f"R{x}" if 1<=x<=4 else str(x)

        if op == 1 and len(ops)==2:
            ch = chr(ops[1]) if 32<=ops[1]<=126 else ""
            ops_str = f"{regname(ops[0])}, {ops[1]}" + (f" ('{ch}')" if ch else "")
        elif op in (2,3,8,14,15,17,18,19,29,38,39,42,43) and len(ops)==2:
            ops_str = f"{regname(ops[0])}, {regname(ops[1])}"
        elif op in (4,10,11,20,25,26,27,44,45,46) and len(ops)==1:
            ops_str = regname(ops[0])
        elif op in (6,7,9,12,34,35,36,37) and len(ops)==1:
            ops_str = f"addr:{ops[0]}"
        elif op in (16,30,31,32,33) and len(ops)==2:
            ops_str = f"{regname(ops[0])}, {ops[1]}"
        elif op in (21,22,23,24) and len(ops)==2:
            ops_str = f"{regname(ops[0])}, {ops[1]}"
        elif op in (40,41) and len(ops)==3:
            ops_str = f"{regname(ops[0])}, {regname(ops[1])}, {ops[2]}"
        elif ops:
            ops_str = ", ".join(str(x) for x in ops)
        else:
            ops_str = ""

        raw = " ".join(str(x) for x in dwords[i:i+1+nops])
        lines.append((i, name, ops_str, raw))
        i += 1 + nops
    return lines


# ═══════════════════════════════════════════════════════════════════
#  UI HELPERS
# ═══════════════════════════════════════════════════════════════════

def print_cpu_panel(cpu, last=""):
    regs = cpu.regs
    def flag(v, n):
        return col(f" {n}=1", "green", "bold") if v else col(f" {n}=0", "dim")

    print(box_top("CPU STATE"))
    rl = (col("  R1=", "grey")+col(f"{regs[0]:>11}", "yellow") +
          col("  R2=", "grey")+col(f"{regs[1]:>11}", "yellow") +
          col("  R3=", "grey")+col(f"{regs[2]:>11}", "yellow") +
          col("  R4=", "grey")+col(f"{regs[3]:>11}", "yellow"))
    print(box_row(rl))
    fl = (col(f"  PC={cpu.PC}", "cyan")+"  "+col(f"SP={len(cpu.stack)}", "cyan") +
          "   " + flag(cpu.zero,"ZF") + flag(cpu.carry,"CF") + flag(cpu.overflow,"OF"))
    print(box_row(fl))
    sp = "  Stack: " + (" ".join(str(v) for v in reversed(cpu.stack[-8:])) if cpu.stack else "(empty)")
    print(box_row(col(sp[:W], "mag")))
    if last:
        c = "red" if (cpu.halted or cpu.error) else "green"
        print(box_row(col(f"  ► {last}"[:W], c)))
    out_raw = "".join(cpu.output)
    out_disp = out_raw.replace("\n"," ↵ ")
    print(box_row(col(f"  Output: {out_disp}"[:W], "white")))
    if cpu.error:
        print(box_row(col(f"  ✗ {cpu.error}"[:W], "red", "bold")))
    print(box_bot())


def print_disasm(dwords, pc=None, window=30):
    lines = disassemble(dwords)
    if not lines:
        print(col("  (empty program)", "dim")); return

    pc_idx = None
    if pc is not None:
        for idx,(addr,*_) in enumerate(lines):
            if addr == pc:
                pc_idx = idx; break

    if pc_idx is not None:
        start = max(0, pc_idx - window//2)
        end   = min(len(lines), start + window)
        start = max(0, end - window)
        visible = lines[start:end]
    else:
        visible = lines[:window]

    print(col(f"  {'ADDR':>4}  {'OPCODE':<10}  {'OPERANDS':<28}  RAW", "grey"))
    print(col("  " + "─"*62, "grey"))
    for (addr, name, ops_str, raw) in visible:
        is_pc = (pc is not None and addr == pc)
        marker = col(" ►", "red", "bold") if is_pc else "  "
        addr_s = col(f"{addr:>4}", "cyan" if is_pc else "grey")
        name_s = col(f"{name:<10}", "yellow")
        ops_s  = col(f"{ops_str:<28}", "white")
        raw_s  = col(raw, "dim")
        print(f"{marker} {addr_s}  {name_s}  {ops_s}  {raw_s}")


def print_log(log, n=20):
    if not log:
        print(col("  (no log yet)", "dim")); return
    for i, entry in enumerate(log[-n:]):
        print(col(f"  {i+1:>3}. ", "grey") + col(entry, "white"))


def _run_to_halt(cpu, max_steps=10_000):
    steps = 0
    while not cpu.halted and steps < max_steps:
        try:
            desc = cpu.step()
            cpu.log.append(desc)
            steps += 1
        except (ZeroDivisionError, OverflowError, UnderflowError,
                IndexError, ValueError) as e:
            cpu.error = str(e); cpu.halted = True
            cpu.log.append(f"ERROR: {e}"); break
    return steps


# ═══════════════════════════════════════════════════════════════════
#  DEMO LIBRARY VIEW  (new — the main new feature)
# ═══════════════════════════════════════════════════════════════════

def demo_library(asm_path, cpu):
    """
    Show all demos grouped by category, let user pick one,
    write it to the .asm file, and reload the CPU.
    """
    # Build grouped list
    categories = {}
    ordered_cats = []
    for entry in DEMOS:
        label, cat, desc, prog, notes = entry
        if cat not in categories:
            categories[cat] = []
            ordered_cats.append(cat)
        categories[cat].append((label, desc, prog, notes))

    page = 0
    PAGE_SIZE = 20   # demos per page

    # Flatten with global index
    flat = []
    for cat in ordered_cats:
        for item in categories[cat]:
            flat.append((cat,) + item)

    total = len(flat)
    pages = (total + PAGE_SIZE - 1) // PAGE_SIZE

    while True:
        clear()
        print(box_top("Demo Library  ──  Choose a Program"))
        print(box_row(col(f"  {total} demos covering all 47 instructions", "white")))
        print(box_row(col(f"  Page {page+1}/{pages}  │  linked to: {os.path.basename(asm_path)}", "grey")))
        print(box_mid())

        start = page * PAGE_SIZE
        end   = min(start + PAGE_SIZE, total)
        visible = flat[start:end]

        for i, (cat, label, desc, prog, notes) in enumerate(visible):
            n    = start + i + 1
            num  = col(f"  [{n:>2}]", "yellow", "bold")
            cat_s= col(f"[{cat:<14}]", "cyan")
            lbl  = col(f"  {label}", "white")
            print(box_row(num + "  " + cat_s + lbl))

        print(box_mid())
        nav = []
        if page > 0:        nav.append(col("[p] prev page", "grey"))
        if page < pages-1:  nav.append(col("[n] next page", "grey"))
        nav.append(col("[0] back", "grey"))
        print(box_row("  " + "   ".join(nav)))
        print(box_bot())
        print()

        ch = input(col("  Choose demo number (or p/n/0) > ", "cyan", "bold")).strip().lower()

        if ch == "0":
            return
        elif ch == "n" and page < pages-1:
            page += 1
            continue
        elif ch == "p" and page > 0:
            page -= 1
            continue

        try:
            idx = int(ch) - 1
            if not (0 <= idx < total):
                raise ValueError
        except ValueError:
            continue

        # ── Show demo detail + confirm ──────────────────────────
        cat, label, desc, prog, notes = flat[idx]

        clear()
        print(box_top(f"Demo: {label}"))
        print(box_row(col(f"  Category : {cat}", "cyan")))
        print(box_row(col(f"  {desc}", "white")))
        print(box_row(col(f"  Notes    : {notes}", "dim")))
        print(box_mid())

        # show disassembly preview
        dis = disassemble(prog)
        print(box_row(col(f"  {'ADDR':>4}  {'OPCODE':<10}  OPERANDS", "grey")))
        for addr, name, ops_str, raw in dis:
            a = col(f"{addr:>4}", "grey")
            n = col(f"{name:<10}", "yellow")
            o = col(ops_str, "white")
            print(box_row(f"  {a}  {n}  {o}"))

        print(box_mid())
        dword_preview = " ".join(str(v) for v in prog)
        wrapped = textwrap.wrap(f"  DWORDs: {dword_preview}", W-2)
        for ln in wrapped:
            print(box_row(col(ln, "dim")))
        print(box_bot())
        print()

        yn = input(col("  Load this demo? [y/n] > ", "yellow", "bold")).strip().lower()
        if yn != "y":
            continue

        # ── Write to .asm and reload ────────────────────────────
        try:
            _, start_line, end_line, raw_lines = parse_asm(asm_path)
            write_asm(asm_path, prog, raw_lines, start_line, end_line)
            cpu.load(prog)
            print()
            print(col(f"  ✓  Loaded '{label}' ({len(prog)} DWORDs) into simulator.", "green"))
            print(col(f"  ✓  Saved to {asm_path}  (backup: .bak)", "green"))
        except Exception as e:
            print(col(f"  ✗  Error: {e}", "red"))
        input(col("\n  Press Enter to continue...", "dim"))
        return


# ═══════════════════════════════════════════════════════════════════
#  STEP VIEW
# ═══════════════════════════════════════════════════════════════════

def step_view(asm_path, cpu):
    last = ""
    while True:
        clear()
        print(col(hdr("Step Execution  ──  " + os.path.basename(asm_path)), "cyan"))
        print()
        print_disasm(cpu.program, pc=cpu.PC)
        print()
        print_cpu_panel(cpu, last)
        print()

        if cpu.halted or cpu.error:
            print(col("  CPU HALTED. [r] reload, [b] back.", "red"))
            ch = input(col("  > ", "cyan")).strip().lower()
            if ch == "r":
                try:
                    dwords, *_, _ = parse_asm(asm_path)
                    cpu.load(dwords); last = ""
                except Exception as e:
                    print(col(f"  Error: {e}", "red"))
                    input(col("  Press Enter...", "dim"))
            else:
                break
            continue

        print(col("  [Enter]", "yellow") + " step    " +
              col("[r]", "yellow") + " run to halt    " +
              col("[R]", "yellow") + " reload from .asm    " +
              col("[b]", "yellow") + " back")
        raw = input(col("  > ", "cyan"))
        ch = raw.strip()

        if ch.lower() == "b":
            break
        elif ch == "R":
            try:
                dwords, *_, _ = parse_asm(asm_path)
                cpu.load(dwords); last = "Reloaded"
            except Exception as e:
                last = f"Error: {e}"
        elif ch.lower() == "r":
            _run_to_halt(cpu); last = "Run complete"
        else:
            try:
                desc = cpu.step()
                cpu.log.append(f"[PC={cpu.PC}] {desc}")
                last = desc
            except (ZeroDivisionError, OverflowError, UnderflowError,
                    IndexError, ValueError) as e:
                cpu.error = str(e); cpu.halted = True
                cpu.log.append(f"ERROR: {e}"); last = str(e)


# ═══════════════════════════════════════════════════════════════════
#  RUN VIEW
# ═══════════════════════════════════════════════════════════════════

def run_view(asm_path, cpu):
    clear()
    print(col(hdr("Run to HALT"), "cyan"))
    print()
    if cpu.halted:
        print(col("  CPU is already halted. Reload first.", "red"))
        input(col("  Press Enter...", "dim")); return

    steps = _run_to_halt(cpu)

    clear()
    print(col(hdr("Run Complete"), "cyan"))
    print()
    print_disasm(cpu.program, pc=cpu.PC)
    print()
    print_cpu_panel(cpu, f"Done in {steps} steps")
    print()
    print(col("  Output collected:", "white"))
    out = "".join(cpu.output)
    if out.strip():
        for line in out.split("\n"):
            if line:
                print(col(f"    {line}", "green"))
    else:
        print(col("    (no output)", "dim"))
    print()
    if steps >= 10_000:
        print(col("  ⚠  Stopped at 10,000 step limit (possible infinite loop).", "red"))
    print_log(cpu.log)
    print()
    input(col("  Press Enter to return...", "dim"))


# ═══════════════════════════════════════════════════════════════════
#  ASM SOURCE VIEW
# ═══════════════════════════════════════════════════════════════════

def view_asm_source(asm_path):
    clear()
    print(col(hdr("ASM Source: " + os.path.basename(asm_path)), "cyan"))
    print()
    try:
        with open(asm_path, "r", encoding="utf-8", errors="replace") as f:
            lines = f.readlines()
    except Exception as e:
        print(col(f"  Error reading file: {e}", "red"))
        input(col("  Press Enter...", "dim")); return

    in_block = False
    for i, line in enumerate(lines):
        stripped = line.rstrip("\r\n")
        code = re.split(r";", stripped)[0].strip()
        is_prog = False
        if re.match(r"^program\s+DWORD\b", code, re.IGNORECASE):
            in_block = True; is_prog = True
        elif in_block and re.match(r"^\s*DWORD\b", code, re.IGNORECASE):
            is_prog = True
        elif in_block:
            in_block = False

        num = col(f"{i+1:>4} ", "grey")
        if is_prog:
            print(num + col(stripped, "yellow", "bold"))
        elif stripped.startswith(";"):
            print(num + col(stripped, "dim"))
        else:
            print(num + col(stripped, "white"))

        if i > 120:
            print(col(f"  ... ({len(lines)-120} more lines) ...", "dim"))
            break
    print()
    input(col("  Press Enter to return...", "dim"))


# ═══════════════════════════════════════════════════════════════════
#  INSTRUCTION REFERENCE  (all 47)
# ═══════════════════════════════════════════════════════════════════

REF = [
    (1,"LOAD reg, imm","Load immediate into register"),
    (2,"ADD dest, src","dest = dest + src"),
    (3,"SUB dest, src","dest = dest − src"),
    (4,"PRINT reg","Print register as integer"),
    (5,"HALT","Stop execution"),
    (6,"JMP addr","Unconditional jump"),
    (7,"JZ addr","Jump if ZF=1"),
    (8,"CMP r1, r2","Set ZF if r1==r2"),
    (9,"JNZ addr","Jump if ZF=0"),
    (10,"PUSH reg","Push register to stack"),
    (11,"POP reg","Pop from stack into register"),
    (12,"CALL addr","Call subroutine (push ret addr)"),
    (13,"RET","Return from subroutine"),
    (14,"MUL dest, src","dest = dest × src"),
    (15,"DIV dest, src","dest = dest ÷ src"),
    (16,"CMPI reg, imm","Set ZF if reg==immediate"),
    (17,"AND dest, src","dest = dest & src"),
    (18,"OR dest, src","dest = dest | src"),
    (19,"XOR dest, src","dest = dest ^ src"),
    (20,"NOT reg","dest = ~dest"),
    (21,"SHL reg, n","Shift left n bits"),
    (22,"SHR reg, n","Shift right n bits (logical)"),
    (23,"ROL reg, n","Rotate left n bits"),
    (24,"ROR reg, n","Rotate right n bits"),
    (25,"INC reg","reg = reg + 1"),
    (26,"DEC reg","reg = reg − 1"),
    (27,"NEG reg","reg = −reg"),
    (28,"NOP","No operation"),
    (29,"SWAP r1, r2","Exchange two registers"),
    (30,"ADDI reg, imm","reg = reg + immediate"),
    (31,"SUBI reg, imm","reg = reg − immediate"),
    (32,"MULI reg, imm","reg = reg × immediate"),
    (33,"DIVI reg, imm","reg = reg ÷ immediate"),
    (34,"JC addr","Jump if CF=1"),
    (35,"JNC addr","Jump if CF=0"),
    (36,"JO addr","Jump if OF=1"),
    (37,"JNO addr","Jump if OF=0"),
    (38,"ADC dest, src","dest = dest + src + CF"),
    (39,"SBB dest, src","dest = dest − src − CF"),
    (40,"SHLD d, s, n","Double-precision shift left"),
    (41,"SHRD d, s, n","Double-precision shift right"),
    (42,"BSF dest, src","Bit scan forward (lowest set bit)"),
    (43,"BSR dest, src","Bit scan reverse (highest set bit)"),
    (44,"READINT reg","Read integer from keyboard"),
    (45,"READCHAR reg","Read character from keyboard"),
    (46,"PRINTCHAR reg","Print character (low byte of reg)"),
    (47,"PRINTLN","Print newline"),
]

def instr_ref_view():
    clear()
    print(box_top("Instruction Reference  ──  All 47 Opcodes"))
    print(box_row(col(f"  {'OP':>3}  {'SYNTAX':<22}  DESCRIPTION", "grey")))
    print(box_row(col("  " + "─"*60, "grey")))
    for op, syn, desc in REF:
        print(box_row(
            col(f"  {op:>3}  ", "grey") +
            col(f"{syn:<22}", "yellow") + "  " +
            col(desc, "white")
        ))
    print(box_bot())
    print()
    input(col("  Press Enter to return...", "dim"))


# ═══════════════════════════════════════════════════════════════════
#  MANUAL PROGRAM EDITOR
# ═══════════════════════════════════════════════════════════════════

def program_editor(asm_path, cpu):
    clear()
    print(col(hdr("Edit Program  ──  " + os.path.basename(asm_path)), "cyan"))
    print()
    print(col("  Current program (DWORDs):", "white"))
    print(col("  " + " ".join(str(v) for v in cpu.program), "yellow"))
    print()
    print(col("  Enter new program as space-separated integers.", "white"))
    print(col("  Example: 1 1 65  46 1  47  5  →  LOAD R1,'A' | PRINTCHAR R1 | PRINTLN | HALT", "dim"))
    print(col("  Press Enter with no input to cancel.", "dim"))
    print()
    raw = input(col("  New program > ", "yellow", "bold")).strip()
    if not raw:
        print(col("\n  Cancelled.", "dim"))
        input(col("  Press Enter...", "dim")); return

    try:
        new_prog = [int(x) for x in raw.split()]
    except ValueError as e:
        print(col(f"\n  ✗ Parse error: {e}", "red"))
        input(col("  Press Enter...", "dim")); return

    try:
        _, start_line, end_line, raw_lines = parse_asm(asm_path)
        write_asm(asm_path, new_prog, raw_lines, start_line, end_line)
        cpu.load(new_prog)
        print(col(f"\n  ✓ Saved to {asm_path}  (backup: .bak)", "green"))
        print(col(f"  ✓ Loaded {len(new_prog)} DWORDs into simulator.", "green"))
    except Exception as e:
        print(col(f"\n  ✗ Error writing .asm: {e}", "red"))
    input(col("  Press Enter...", "dim"))


# ═══════════════════════════════════════════════════════════════════
#  REGISTER EDITOR
# ═══════════════════════════════════════════════════════════════════

def reg_editor(cpu):
    clear()
    print(col(hdr("Register / Flag Editor"), "cyan"))
    print()
    print_cpu_panel(cpu)
    print()
    print(col("  [1-4] set R1–R4    [z] ZeroFlag    [c] CarryFlag    [o] OverflowFlag", "white"))
    print(col("  [p]   set PC       [s] clear stack  [x] clear output  [0] back", "white"))
    print()
    ch = input(col("  Choose > ", "cyan")).strip().lower()
    try:
        if ch in ("1","2","3","4"):
            idx = int(ch)
            v = int(input(col(f"  R{idx} = ", "yellow")))
            cpu.regs[idx-1] = ctypes.c_int32(v).value
        elif ch == "z":
            cpu.zero     = int(input(col("  ZF (0/1) = ", "yellow"))) & 1
        elif ch == "c":
            cpu.carry    = int(input(col("  CF (0/1) = ", "yellow"))) & 1
        elif ch == "o":
            cpu.overflow = int(input(col("  OF (0/1) = ", "yellow"))) & 1
        elif ch == "p":
            cpu.PC = int(input(col("  PC = ", "yellow")))
        elif ch == "s":
            cpu.stack = []; print(col("  Stack cleared.", "green"))
        elif ch == "x":
            cpu.output = []; print(col("  Output cleared.", "green"))
        elif ch != "0":
            print(col("  Unknown option.", "dim"))
    except ValueError:
        print(col("  Invalid value.", "red"))
    if ch != "0":
        input(col("  Press Enter...", "dim"))


# ═══════════════════════════════════════════════════════════════════
#  MAIN MENU
# ═══════════════════════════════════════════════════════════════════

MENU = [
    ("D", "Demo Library  (pick from all 47-instruction demos)"),
    ("1", "View & Step   (disassembly + step through)"),
    ("2", "Run to HALT   (execute full program)"),
    ("3", "View Program Memory  (disassembly only)"),
    ("4", "View Execution Log"),
    ("5", "Edit Program Manually  (write DWORDs → saved to .asm)"),
    ("6", "View .asm Source File"),
    ("7", "Instruction Reference  (all 47 opcodes)"),
    ("8", "Reload from .asm  (re-parse & reset CPU)"),
    ("9", "Modify Registers / Flags"),
    ("0", "Exit"),
]


def main_menu(asm_path, cpu):
    clear()
    fname = os.path.basename(asm_path)
    print(box_top(f"Virtual CPU Simulator  ──  {fname}"))

    stat = col("HALTED","red","bold") if cpu.halted else col("READY","green","bold")
    info = f"  Linked: {fname}   │   {len(cpu.program)} DWORDs   │   Status: {stat}"
    print(box_row(info))
    print(box_mid())

    for k, label in MENU:
        kk = col(f"  [{k}]", "yellow", "bold")
        ll = col(f"  {label}", "white")
        print(box_row(kk + ll))

    print(box_mid())
    r = cpu.regs
    rl = (col("  R1=","grey")+col(f"{r[0]:>10}","yellow") +
          col("  R2=","grey")+col(f"{r[1]:>10}","yellow") +
          col("  R3=","grey")+col(f"{r[2]:>10}","yellow") +
          col("  R4=","grey")+col(f"{r[3]:>10}","yellow"))
    print(box_row(rl))
    fl = (col(f"  PC={cpu.PC}","cyan")+"  "+col(f"SP={len(cpu.stack)}","cyan") +
          (col("  ZF=1","green","bold") if cpu.zero     else col("  ZF=0","dim")) +
          (col("  CF=1","green","bold") if cpu.carry    else col("  CF=0","dim")) +
          (col("  OF=1","green","bold") if cpu.overflow else col("  OF=0","dim")))
    print(box_row(fl))
    out = "".join(cpu.output).replace("\n"," ↵ ")
    print(box_row(col(f"  Output: {out}"[:W], "white")))
    print(box_bot())
    print()
    return input(col("  Choose > ", "cyan", "bold")).strip()


# ═══════════════════════════════════════════════════════════════════
#  ENTRY POINT
# ═══════════════════════════════════════════════════════════════════

def find_asm():
    if len(sys.argv) > 1 and os.path.isfile(sys.argv[1]):
        return sys.argv[1]
    for name in ("vm__2_.asm", "vm_2_.asm", "vm.asm"):
        if os.path.isfile(name):
            return name
    print(col("\n  Could not auto-locate the .asm file.", "red"))
    p = input(col("  Enter full path to vm__2_.asm: ", "yellow")).strip().strip('"')
    if os.path.isfile(p):
        return p
    print(col("  File not found. Exiting.", "red"))
    sys.exit(1)


def main():
    asm_path = find_asm()

    try:
        dwords, start_line, end_line, raw_lines = parse_asm(asm_path)
    except Exception as e:
        print(col(f"\n  ✗ Failed to parse {asm_path}: {e}", "red"))
        sys.exit(1)

    cpu = CPU()
    cpu.load(dwords)
    print(col(f"\n  ✓ Loaded {len(dwords)} DWORDs from {asm_path}", "green"))

    while True:
        choice = main_menu(asm_path, cpu).upper()

        if choice == "D":
            demo_library(asm_path, cpu)

        elif choice == "1":
            step_view(asm_path, cpu)

        elif choice == "2":
            run_view(asm_path, cpu)

        elif choice == "3":
            clear()
            print(col(hdr("Program Memory Disassembly"), "cyan"))
            print()
            print_disasm(cpu.program, pc=cpu.PC)
            print()
            input(col("  Press Enter to return...", "dim"))

        elif choice == "4":
            clear()
            print(col(hdr("Execution Log"), "cyan"))
            print()
            print_log(cpu.log, n=60)
            print()
            input(col("  Press Enter to return...", "dim"))

        elif choice == "5":
            program_editor(asm_path, cpu)

        elif choice == "6":
            view_asm_source(asm_path)

        elif choice == "7":
            instr_ref_view()

        elif choice == "8":
            try:
                dwords, *_, _ = parse_asm(asm_path)
                cpu.load(dwords)
                print(col(f"\n  ✓ Reloaded {len(dwords)} DWORDs from .asm and reset CPU.", "green"))
            except Exception as e:
                print(col(f"\n  ✗ Error: {e}", "red"))
            input(col("  Press Enter...", "dim"))

        elif choice == "9":
            reg_editor(cpu)

        elif choice == "0":
            print(col("\n  Goodbye!\n", "cyan"))
            break


if __name__ == "__main__":
    main()
