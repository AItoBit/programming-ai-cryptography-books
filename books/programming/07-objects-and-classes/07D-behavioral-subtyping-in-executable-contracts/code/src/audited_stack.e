class AUDITED_STACK

inherit
    LAB_STACK
        redefine put end

create
    make

feature -- Successful insertions since construction

    writes: NATURAL_64

    put (value: INTEGER)
        do
            writes := audit_step (writes)
            Precursor (value)
        ensure then
            guarded_increment: (old writes < {NATURAL_64}.max_value) implies (writes = old writes + 1)
            saturated: (old writes = {NATURAL_64}.max_value) implies (writes = old writes)
        end

    audit_step (previous: NATURAL_64): NATURAL_64
        do
            Result := previous
            if previous < {NATURAL_64}.max_value then
                Result := previous + 1
            end
        end

end
