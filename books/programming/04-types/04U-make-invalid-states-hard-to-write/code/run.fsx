#load "Library.fs"
open System
open Library

let code = function BeforeActivity -> "before" | Overdue -> "overdue" | CalendarOverflow -> "overflow"
let report (loan: Loan<'Status>) day =
    match giveBack loan day with
    | Ok (_, receipt) -> sprintf "ok:%u:%u:%u" (due loan) receipt.DaysLate receipt.Id
    | Error err -> code err

let scenario start renewal returned =
    match checkout (available 19u) start with
    | Error err -> code err
    | Ok loan ->
        match renewal with
        | None -> report loan returned
        | Some time ->
            match renew loan time with
            | Ok changed -> report changed returned
            | Error err -> code err

for line in IO.File.ReadLines(fsi.CommandLineArgs[1]) |> Seq.skip 1 do
    let v = line.Split(',')
    let renewal = if v[2] = "-" then None else Some (UInt32.Parse v[2])
    let actual = scenario (UInt32.Parse v[1]) renewal (UInt32.Parse v[3])
    if actual <> v[4] then failwithf "%s: %s <> %s" v[0] actual v[4]
    printfn "%s,%s" v[0] actual

let loan = match checkout (available 8u) 10u with Ok value -> value | Error x -> failwithf "%A" x
match renew loan 25u, giveBack loan 25u with
| Error Overdue, Ok (_, receipt) when receipt.DaysLate = 1u ->
    printfn "Failed renewal still allows return of the original loan."
| other -> failwithf "Unexpected boundary behavior: %A" other

