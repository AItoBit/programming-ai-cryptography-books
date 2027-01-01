module Library

type Error = BeforeActivity | Overdue | CalendarOverflow
type Available = private Available of uint32
type Fresh = Fresh
type Renewed = Renewed
type Loan<'Status> = private Loan of id:uint32 * due:uint32 * activity:uint32
type Receipt = { Id:uint32; DaysLate:uint32 }

let available id = Available id
let private plus date delta =
    let result = uint64 date + uint64 delta
    if result <= uint64 System.UInt32.MaxValue then Ok (uint32 result)
    else Error CalendarOverflow

let checkout (Available id) (day:uint32) : Result<Loan<Fresh>, Error> =
    plus day 14u |> Result.map (fun due -> Loan(id, due, day))

let renew (Loan(id, due, last): Loan<Fresh>) (day:uint32) : Result<Loan<Renewed>, Error> =
    if day < last then Error BeforeActivity
    elif day > due then Error Overdue
    else plus due 7u |> Result.map (fun newDue -> Loan(id, newDue, day))

let due (Loan(_, deadline, _): Loan<'Status>) = deadline

let giveBack (Loan(id, due, last): Loan<'Status>) (day:uint32) : Result<Available * Receipt, Error> =
    if day < last then Error BeforeActivity
    else
        let late = if day > due then day - due else 0u
        Ok (Available id, { Id=id; DaysLate=late })

