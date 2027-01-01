class DROPPING_STACK
        -- Deliberate counterexample for this contract.

inherit
    LAB_STACK
        redefine put end

create
    make

feature

    put (value: INTEGER)
        do
            if count = 0 or else top /= value then
                Precursor (value)
            end
        end

end
