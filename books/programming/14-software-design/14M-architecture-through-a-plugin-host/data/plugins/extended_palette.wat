(module
  (import "palette" "color" (func $color (param i32) (result i32)))
  (func (export "shade") (param $x i32) (param $y i32) (result i32)
    local.get $x call $color))
