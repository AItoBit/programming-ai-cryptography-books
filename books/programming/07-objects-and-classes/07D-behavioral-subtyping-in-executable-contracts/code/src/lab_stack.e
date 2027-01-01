class LAB_STACK

create
    make

feature {NONE} -- Storage

    values: ARRAYED_LIST [INTEGER]

feature -- Public operations

    make (limit: INTEGER)
        require
            positive_limit: limit > 0
        do
            capacity := limit
            create values.make (limit)
        ensure
            empty: count = 0
            fixed_limit: capacity = limit
        end

    capacity: INTEGER

    count: INTEGER
        do
            Result := values.count
        end

    top: INTEGER
        require
            nonempty: count > 0
        do
            Result := values.last
        end

    snapshot: ARRAYED_LIST [INTEGER]
            -- A copy. The caller can mutate it without affecting Current.
        do
            Result := values.twin
        ensure
            equal_size: Result.count = count
        end

    put (value: INTEGER)
        require
            room: count < capacity
        do
            values.extend (value)
        ensure
            appended_one: count = old count + 1
            new_top: top = value
            retained_prefix: begins_with (old snapshot)
            same_limit: capacity = old capacity
        end

    pop
        require
            nonempty: count > 0
        do
            values.finish
            values.remove
        ensure
            removed_one: count = old count - 1
            retained_prefix: is_prefix_of (old snapshot)
            same_limit: capacity = old capacity
        end

feature {NONE} -- Contract observers

    begins_with (prefix: ARRAYED_LIST [INTEGER]): BOOLEAN
        local
            i: INTEGER
        do
            Result := prefix.count <= count
            from i := 1 until i > prefix.count or else not Result loop
                Result := values.i_th (i) = prefix.i_th (i)
                i := i + 1
            end
        end

    is_prefix_of (previous: ARRAYED_LIST [INTEGER]): BOOLEAN
        local
            i: INTEGER
        do
            Result := count <= previous.count
            from i := 1 until i > count or else not Result loop
                Result := values.i_th (i) = previous.i_th (i)
                i := i + 1
            end
        end

invariant
    positive_capacity: capacity > 0
    within_capacity: count <= capacity

end
