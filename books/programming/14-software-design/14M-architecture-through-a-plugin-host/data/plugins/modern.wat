(module
  (func (export "shade_v2") (param $x i32) (param $y i32) (param $strength i32) (result i32)
    local.get $x i32.const 10 i32.mul
    local.get $y i32.const 20 i32.mul i32.add
    i32.const 3 i32.add local.get $strength i32.add))
