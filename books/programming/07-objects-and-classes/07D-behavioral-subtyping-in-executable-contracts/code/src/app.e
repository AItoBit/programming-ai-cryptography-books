class APP

inherit
    ARGUMENTS_32

create
    make

feature {NONE}

    make
        local
            subject: LAB_STACK
            audited: AUDITED_STACK
            mirror: ARRAYED_LIST [INTEGER]
        do
            if argument_count /= 1 then
                io.put_string ("usage: contracts valid|broken|full|empty%N")
            elseif argument (1).same_string ("valid") then
                create audited.make (3)
                check
                    saturates_at_limit: audited.audit_step ({NATURAL_64}.max_value) = {NATURAL_64}.max_value
                    final_increment: audited.audit_step ({NATURAL_64}.max_value - 1) = {NATURAL_64}.max_value
                end
                subject := audited
                subject.put (7)
                subject.put (7)
                subject.put (-2)
                emit ("full", subject)
                mirror := subject.snapshot
                mirror.wipe_out
                emit ("copied", subject)
                subject.pop
                emit ("popped", subject)
                subject.put (5)
                emit ("restored", subject)
                io.put_string ("writes,")
                io.put_natural_64 (audited.writes)
                io.put_new_line
            elseif argument (1).same_string ("broken") then
                create {DROPPING_STACK} subject.make (2)
                subject.put (7)
                emit ("before_duplicate", subject)
                subject.put (7)
                emit ("unexpected_acceptance", subject)
            elseif argument (1).same_string ("full") then
                create subject.make (1)
                subject.put (1)
                subject.put (2)
                emit ("unexpected_acceptance", subject)
            elseif argument (1).same_string ("empty") then
                create subject.make (1)
                subject.pop
                emit ("unexpected_acceptance", subject)
            else
                io.put_string ("unknown scenario%N")
            end
        end

    emit (label: STRING; subject: LAB_STACK)
        local
            contents: ARRAYED_LIST [INTEGER]
            i: INTEGER
        do
            contents := subject.snapshot
            io.put_string (label)
            io.put_character (',')
            io.put_integer (subject.count)
            from i := 1 until i > contents.count loop
                io.put_character (',')
                io.put_integer (contents.i_th (i))
                i := i + 1
            end
            io.put_new_line
        end
end
