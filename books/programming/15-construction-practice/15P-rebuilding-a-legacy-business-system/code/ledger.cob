       >>source format free
identification division.
program-id. ledger-cobol.
environment division.
configuration section.
repository. function all intrinsic.
data division.
working-storage section.
01 incoming pic x(128).
01 record-size binary-long.
01 record-id pic x(4).
01 polarity pic x.
01 magnitude-text pic x(6).
01 basis-text pic x(5).
01 memo pic x(6).
01 magnitude pic 9(6) comp-3.
01 basis pic 9(5) comp-3.
01 amount pic s9(7) comp-3.
01 written-amount pic -(6)9.
01 memo-pos binary-long.
01 memo-byte pic x.
01 valid-memo pic 9.
procedure division.
    perform until 1 = 2
        move spaces to incoming
        accept incoming
        if incoming = "END" stop run end-if
        perform convert-record
    end-perform
    stop run.

convert-record.
    compute record-size = length(trim(incoming trailing))
    move incoming(1:4) to record-id
    move incoming(5:1) to polarity
    move incoming(6:6) to magnitude-text
    move incoming(12:5) to basis-text
    move incoming(17:6) to memo
    move 1 to valid-memo
    perform varying memo-pos from 1 by 1 until memo-pos > 6
        move memo(memo-pos:1) to memo-byte
        if memo-byte not = space
            and (memo-byte < "A" or memo-byte > "Z")
            and (memo-byte < "0" or memo-byte > "9")
            move 0 to valid-memo
        end-if
    end-perform
    if record-size < 16 or record-size > 22
        or record-id is not numeric
        or (polarity not = "+" and polarity not = "-")
        or magnitude-text is not numeric or basis-text is not numeric
        or valid-memo = 0
        display "reject"
        exit paragraph
    end-if
    compute magnitude = numval(magnitude-text)
    compute basis = numval(basis-text)
    if basis > 10000
        display "reject"
        exit paragraph
    end-if
    compute amount = integer((magnitude * basis + 5000) / 10000)
    if polarity = "-" compute amount = 0 - amount end-if
    move amount to written-amount
    display "ok|" record-id "|" trim(written-amount) "|"
        trim(memo trailing).
