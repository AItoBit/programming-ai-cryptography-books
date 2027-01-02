(module
  (func (export "shade") (param $x i32) (param $y i32) (result i32)
    local.get $x i32.const 10 i32.mul
    local.get $y i32.const 20 i32.mul i32.add
    i32.const 3 i32.add))
