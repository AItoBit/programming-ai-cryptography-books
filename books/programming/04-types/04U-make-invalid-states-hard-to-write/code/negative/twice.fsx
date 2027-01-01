#load "../Library.fs"
open Library
let first = match checkout (available 1u) 0u with Ok l -> l | Error e -> failwithf "%A" e
let renewed = match renew first 1u with Ok l -> l | Error e -> failwithf "%A" e
renew renewed 2u |> ignore
