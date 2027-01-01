module {
  func.func @chain(%column: i32) -> i32 {
    %zero = arith.constant 0 : i32
    %s0 = arith.constant 0 : i32
    %v0_0 = arith.addi %s0, %column : i32
    %s1 = arith.constant 17 : i32
    %v1_0 = arith.addi %s1, %column : i32
    %v1_1 = arith.addi %v1_0, %v0_0 : i32
    %s2 = arith.constant 34 : i32
    %v2_0 = arith.addi %s2, %column : i32
    %v2_1 = arith.addi %v2_0, %v1_1 : i32
    %s3 = arith.constant 51 : i32
    %v3_0 = arith.addi %s3, %column : i32
    %v3_1 = arith.addi %v3_0, %v2_1 : i32
    %s4 = arith.constant 68 : i32
    %v4_0 = arith.addi %s4, %column : i32
    %v4_1 = arith.addi %v4_0, %v3_1 : i32
    %sum0 = arith.addi %zero, %v0_0 : i32
    %sum1 = arith.addi %sum0, %v1_1 : i32
    %sum2 = arith.addi %sum1, %v2_1 : i32
    %sum3 = arith.addi %sum2, %v3_1 : i32
    %sum4 = arith.addi %sum3, %v4_1 : i32
    return %sum4 : i32
  }
  func.func @diamond(%column: i32) -> i32 {
    %zero = arith.constant 0 : i32
    %s1 = arith.constant 17 : i32
    %v1_0 = arith.addi %s1, %column : i32
    %s2 = arith.constant 34 : i32
    %v2_0 = arith.addi %s2, %column : i32
    %v2_1 = arith.addi %v2_0, %v1_0 : i32
    %s3 = arith.constant 51 : i32
    %v3_0 = arith.addi %s3, %column : i32
    %v3_1 = arith.addi %v3_0, %v1_0 : i32
    %s0 = arith.constant 0 : i32
    %v0_0 = arith.addi %s0, %column : i32
    %v0_1 = arith.addi %v0_0, %v2_1 : i32
    %v0_2 = arith.addi %v0_1, %v3_1 : i32
    %s4 = arith.constant 68 : i32
    %v4_0 = arith.addi %s4, %column : i32
    %v4_1 = arith.addi %v4_0, %v0_2 : i32
    %v4_2 = arith.addi %v4_1, %v2_1 : i32
    %sum0 = arith.addi %zero, %v0_2 : i32
    %sum1 = arith.addi %sum0, %v1_0 : i32
    %sum2 = arith.addi %sum1, %v2_1 : i32
    %sum3 = arith.addi %sum2, %v3_1 : i32
    %sum4 = arith.addi %sum3, %v4_2 : i32
    return %sum4 : i32
  }
  func.func @mixed(%column: i32) -> i32 {
    %zero = arith.constant 0 : i32
    %s1 = arith.constant 17 : i32
    %v1_0 = arith.addi %s1, %column : i32
    %s4 = arith.constant 68 : i32
    %v4_0 = arith.addi %s4, %column : i32
    %s3 = arith.constant 51 : i32
    %v3_0 = arith.addi %s3, %column : i32
    %v3_1 = arith.addi %v3_0, %v1_0 : i32
    %s5 = arith.constant 85 : i32
    %v5_0 = arith.addi %s5, %column : i32
    %v5_1 = arith.addi %v5_0, %v1_0 : i32
    %v5_2 = arith.addi %v5_1, %v4_0 : i32
    %s0 = arith.constant 0 : i32
    %v0_0 = arith.addi %s0, %column : i32
    %v0_1 = arith.addi %v0_0, %v5_2 : i32
    %s2 = arith.constant 34 : i32
    %v2_0 = arith.addi %s2, %column : i32
    %v2_1 = arith.addi %v2_0, %v0_1 : i32
    %v2_2 = arith.addi %v2_1, %v1_0 : i32
    %s6 = arith.constant 102 : i32
    %v6_0 = arith.addi %s6, %column : i32
    %v6_1 = arith.addi %v6_0, %v2_2 : i32
    %v6_2 = arith.addi %v6_1, %v3_1 : i32
    %v6_3 = arith.addi %v6_2, %v5_2 : i32
    %s7 = arith.constant 119 : i32
    %v7_0 = arith.addi %s7, %column : i32
    %v7_1 = arith.addi %v7_0, %v0_1 : i32
    %v7_2 = arith.addi %v7_1, %v6_3 : i32
    %s8 = arith.constant 136 : i32
    %v8_0 = arith.addi %s8, %column : i32
    %v8_1 = arith.addi %v8_0, %v2_2 : i32
    %v8_2 = arith.addi %v8_1, %v6_3 : i32
    %v8_3 = arith.addi %v8_2, %v7_2 : i32
    %sum0 = arith.addi %zero, %v0_1 : i32
    %sum1 = arith.addi %sum0, %v1_0 : i32
    %sum2 = arith.addi %sum1, %v2_2 : i32
    %sum3 = arith.addi %sum2, %v3_1 : i32
    %sum4 = arith.addi %sum3, %v4_0 : i32
    %sum5 = arith.addi %sum4, %v5_2 : i32
    %sum6 = arith.addi %sum5, %v6_3 : i32
    %sum7 = arith.addi %sum6, %v7_2 : i32
    %sum8 = arith.addi %sum7, %v8_3 : i32
    return %sum8 : i32
  }
}
