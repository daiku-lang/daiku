hw.module @Operations(in %a : i8, in %b : i8, in %s : i1, out sum : i8, out difference : i8, out product : i8, out bitAnd : i8, out bitOr : i8, out bitXor : i8, out inverse : i8, out choice : i8, out equal : i1, out notEqual : i1, out lessUnsigned : i1, out lessEqualUnsigned : i1, out greaterUnsigned : i1, out greaterEqualUnsigned : i1, out lessSigned : i1, out lessEqualSigned : i1, out greaterSigned : i1, out greaterEqualSigned : i1, out middle : i3, out joined : i17, out repeated : i24, out shiftLeft : i8, out shiftRightLogical : i8, out shiftRightArithmetic : i8, out odd : i1, out wide : i100, out anything : i8) {
  %0 = comb.add %a, %b {sv.namehint = "_sumValue"} : i8
  %1 = comb.sub %a, %b {sv.namehint = "_differenceValue"} : i8
  %2 = comb.mul %a, %b {sv.namehint = "_productValue"} : i8
  %3 = comb.and %a, %b {sv.namehint = "_bitAndValue"} : i8
  %4 = comb.or %a, %b {sv.namehint = "_bitOrValue"} : i8
  %5 = comb.xor %a, %b {sv.namehint = "_bitXorValue"} : i8
  %6 = hw.constant -1 : i8
  %7 = comb.xor %a, %6 {sv.namehint = "_inverseValue"} : i8
  %8 = comb.mux %s, %a, %b {sv.namehint = "_choiceValue"} : i8
  %9 = comb.icmp eq %a, %b {sv.namehint = "_equalValue"} : i8
  %10 = comb.icmp ne %a, %b {sv.namehint = "_notEqualValue"} : i8
  %11 = comb.icmp ult %a, %b {sv.namehint = "_lessUnsignedValue"} : i8
  %12 = comb.icmp ule %a, %b {sv.namehint = "_lessEqualUnsignedValue"} : i8
  %13 = comb.icmp ugt %a, %b {sv.namehint = "_greaterUnsignedValue"} : i8
  %14 = comb.icmp uge %a, %b {sv.namehint = "_greaterEqualUnsignedValue"} : i8
  %15 = comb.icmp slt %a, %b {sv.namehint = "_lessSignedValue"} : i8
  %16 = comb.icmp sle %a, %b {sv.namehint = "_lessEqualSignedValue"} : i8
  %17 = comb.icmp sgt %a, %b {sv.namehint = "_greaterSignedValue"} : i8
  %18 = comb.icmp sge %a, %b {sv.namehint = "_greaterEqualSignedValue"} : i8
  %19 = comb.extract %a from 2 {sv.namehint = "_middleValue"} : (i8) -> i3
  %20 = comb.concat %a, %b, %s {sv.namehint = "_joinedValue"} : i8, i8, i1
  %21 = comb.replicate %a {sv.namehint = "_repeatedValue"} : (i8) -> i24
  %22 = comb.shl %a, %b {sv.namehint = "_shiftLeftValue"} : i8
  %23 = comb.shru %a, %b {sv.namehint = "_shiftRightLogicalValue"} : i8
  %24 = comb.shrs %a, %b {sv.namehint = "_shiftRightArithmeticValue"} : i8
  %25 = comb.parity %a {sv.namehint = "_oddValue"} : i8
  %26 = hw.constant -633825300114114700748351602681 : i100
  %27 = hw.constant 0 : i8
  hw.output %0, %1, %2, %3, %4, %5, %7, %8, %9, %10, %11, %12, %13, %14, %15, %16, %17, %18, %19, %20, %21, %22, %23, %24, %25, %26, %27 : i8, i8, i8, i8, i8, i8, i8, i8, i1, i1, i1, i1, i1, i1, i1, i1, i1, i1, i3, i17, i24, i8, i8, i8, i1, i100, i8
}
