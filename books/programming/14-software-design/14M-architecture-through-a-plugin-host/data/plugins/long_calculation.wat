(module
  (func (export "shade") (param i32 i32) (result i32) (local $n i32)
    i32.const 8000 local.set $n
    (loop $progress
      local.get $n i32.const 1 i32.sub
      local.tee $n
      br_if $progress)
    i32.const 10))
