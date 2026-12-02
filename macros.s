# instruction_set960
# Copyright (c) 2026-2027, Joshua Scoggins
# All rights reserved.
# 
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#     * Redistributions of source code must retain the above copyright
#       notice, this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
# 
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
# ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
# WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
# DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR 
# ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
# (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
# LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
# ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
# (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
# SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.

# --------------------------------------
# atomic operations
# --------------------------------------
# the i960 provides two atomic operations: atadd, atmod
# The two instructions have the following generic form:
# 1. Align memory address to 4-byte boundaries
# 2. Atomically load from this aligned memory address into a temporary (let's call it temp)
# 3. Perform instruction specific operation that manipulates temp and saves the result into temp2.
# 4. temp2 is atomically written to the aligned memory address
# 5. temp is saved to the dest (or src/dest) register

# instruction: atadd addr, src, dest
# formula: (+ temp src)
# cycle count: 17

# instruction: atmod addr, mask, src/dest
# formula: (or (and src/dest mask) 
# 			   (and temp (not mask)))
# cycle count: 20

# atomic increment - load a value from memory atomically, increment it, 
# and then atomically write it back. 
# The original value is saved in the destination register
.macro atincr addr, dest
	atadd \addr, 1, \dest
.endm

# atomic load - load a value from memory atomically and then write that same value back into memory
.macro atload addr, dest
	atadd \addr, 0, \dest
.endm
	
# atomic swap - swap the contents of a register with the data at a given memory address
# uses a temporary register (default is r3) to hold the necessary mask
.macro atswap addr, src_dest, tmp=r3
	ldconst 0xFFFFFFFF, \tmp
	atmod \addr, \tmp, \src_dest
.endm

# it is possible to do atomic byte stores but it has to be very carefully planned
# ldconst 0xFF, r3
# atmod \addr, r3, \src/dst
# 
# This sequence would save only the lowest byte atomically to memory and get the old value back

# then this sequence would be the next byte in the aligned word
# ldconst 0x0000FF00, r3 
# atmod \addr, r3, \src/dst 

# --------------------------------------
# comparison operations
# --------------------------------------

# twixto -> ordinal form of twixt which checks to see if a given value is between a bottom and top value
# modifies condition code register
.macro twixto bottom, value, top
	cmpo \top, \value
	concmpo \bottom, \value
.endm

# twixti -> integer form of twixt which checks to see if a given value is between a bottom and top value
# modifies condition code register
.macro twixti bottom, value, top
	cmpi \top, \value
	concmpi \bottom, \value
.endm

# cmpoz -> compare ordinal with zero 
.macro cmpoz src
	cmpo 0, \src
.endm

.macro cmpiz src
	cmpi 0, \src
.endm



# --------------------------------------
# bit manipulation operations
# --------------------------------------
.macro transferbit src, srcbitpos, dest, destbitpos
	chkbit \srcbitpos, \src
	alterbit \destbitpos, \dest, \dest
.endm


# four address version of extract, the normal version of extract overwrites src/dest which isn't always desired
.macro extract4 bitpos, len, src, dest
	mov \src, \dest
	extract \bitpos, \len, \dest
.endm

# fault operations that are a little goofy but still something that may be useful
.macro fault_if_bit_set bitpos, src
	chkbit \bitpos, \src
	faulto
.endm

.macro fault_if_bit_clear bitpos, src
	chkbit \bitpos, \src
	faultno
.endm

# --------------------------------------
# math operations
# --------------------------------------

# make a given number even
.macro mkeven src, dest
	clrbit 0, \src, \dest
.endm

.macro mkodd src, dest
	setbit 0, \src, \dest
.endm

# --------------------------------------
# misc operations
# --------------------------------------

# retrieve the contents of the arithmetic controls
.macro getac dest
	modac 0, 0, \dest
.endm

.macro getcc dest
	getac \dest
	and 0b111, \dest, \dest
.endm

.macro setac src, dest, tmp=r3
	ldconst 0xFFFFFFFF, \tmp
	modac \tmp, \src, \dest
.endm


.macro getpc dest
	modpc 0, 0, \dest
.endm

.macro gettc dest
	modtc 0, 0, \dest
.endm

# --------------------------------------
# branch operations
# --------------------------------------

.macro branch_if_msb_set src, targ
	bbs 31, \src, \targ
.endm

.macro branch_if_msb_clear src, targ
	bbc 31, \src, \targ
.endm


.macro branch_if_lsb_set src, targ
	bbs 0, \src, \targ
.endm

.macro branch_if_lsb_clear src, targ
	bbc 0, \src, \targ
.endm

.macro cmpobez src, targ
	cmpobe 0, \src, \targ
.endm

.macro cmpobnez src, targ
	cmpobne 0, \src, \targ
.endm

.macro cmpobgz src, targ
	cmpobg 0, \src, \targ
.endm

.macro cmpobgez src, targ
	cmpobge 0, \src, \targ
.endm

.macro cmpoblz src, targ
	cmpobl 0, \src, \targ
.endm

.macro cmpoblez src, targ
	cmpoble 0, \src, \targ
.endm

# cmpib*z forms that make sense
.macro cmpibez src, targ
	cmpibe 0, \src, \targ
.endm

.macro cmpibnez src, targ
	cmpibne 0, \src, \targ
.endm

.macro cmpibgz src, targ
	cmpibg 0, \src, \targ
.endm

.macro cmpibgez src, targ
	cmpibge 0, \src, \targ
.endm

.macro cmpiblz src, targ
	cmpibl 0, \src, \targ
.endm

.macro cmpiblez src, targ
	cmpible 0, \src, \targ
.endm

# merged cmpr and branch target
.macro cmprbo src1, src2, targ
	cmpr \src1, \src2
	bo \targ
.endm

.macro cmprbno src1, src2, targ
	cmpr \src1, \src2
	bno \targ
.endm

.macro cmprbe src1, src2, targ
	cmpr \src1, \src2
	be \targ
.endm

.macro cmprbne src1, src2, targ
	cmpr \src1, \src2
	bne \targ
.endm

.macro cmprbl src1, src2, targ
	cmpr \src1, \src2
	bl \targ
.endm

.macro cmprble src1, src2, targ
	cmpr \src1, \src2
	ble \targ
.endm
.macro cmprbg src1, src2, targ
	cmpr \src1, \src2
	bg \targ
.endm

.macro cmprbge src1, src2, targ
	cmpr \src1, \src2
	bge \targ
.endm

# merged cmprl and branch target
.macro cmprlbo src1, src2, targ
	cmprl \src1, \src2
	bo \targ
.endm

.macro cmprlbno src1, src2, targ
	cmprl \src1, \src2
	bno \targ
.endm

.macro cmprlbe src1, src2, targ
	cmprl \src1, \src2
	be \targ
.endm

.macro cmprlbne src1, src2, targ
	cmprl \src1, \src2
	bne \targ
.endm

.macro cmprlbl src1, src2, targ
	cmprl \src1, \src2
	bl \targ
.endm

.macro cmprlble src1, src2, targ
	cmprl \src1, \src2
	ble \targ
.endm
.macro cmprlbg src1, src2, targ
	cmprl \src1, \src2
	bg \targ
.endm

.macro cmprlbge src1, src2, targ
	cmprl \src1, \src2
	bge \targ
.endm

# --------------------------------------
# conversion operations
# --------------------------------------
