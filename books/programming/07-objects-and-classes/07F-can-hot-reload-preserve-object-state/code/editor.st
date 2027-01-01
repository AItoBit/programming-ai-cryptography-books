Object subclass: RLabel [
    | title subtitle |

    RLabel class >> legacy: text [
        ^self new initialize: text second: nil
    ]

    RLabel class >> split: raw [
        | index |
        index := raw indexOf: $|.
        (index <= 1 or: [index = raw size]) ifTrue: [^nil].
        (raw occurrencesOf: $|) = 1 ifFalse: [^nil].
        ^self new initialize: (raw copyFrom: 1 to: index - 1)
                second: (raw copyFrom: index + 1 to: raw size)
    ]

    initialize: first second: second [
        title := first.
        subtitle := second.
        ^self
    ]

    isSplit [ ^subtitle notNil ]

    wire [
        subtitle isNil ifTrue: [^title].
        ^title , '|' , subtitle
    ]
]

Object subclass: RNote [
    | noteId revision fields |
    RNote class >> key: key revision: stamp raw: raw [
        ^self new initialize: key revision: stamp raw: raw
    ]
    initialize: key revision: stamp raw: raw [
        (key isEmpty or: [stamp < 0 or: [stamp > 2147483647]]) ifTrue: [
            self error: 'invalid note identity or revision'].
        noteId := key.
        revision := stamp.
        fields := RLabel legacy: raw.
        ^self
    ]
    key [ ^noteId ]
    revision [ ^revision ]
    advance [ revision := revision + 1 ]
    fields [ ^fields ]
    fields: value [ fields := value ]
    trace [
        ^noteId , ':' , revision printString , ':' ,
          (fields isSplit ifTrue: ['split'] ifFalse: ['legacy']) , ':' , fields wire
    ]
]

Object subclass: REdit [
    | noteId baseRevision fields |
    REdit class >> key: key base: stamp raw: raw [
        ^self new initialize: key base: stamp raw: raw
    ]
    initialize: key base: stamp raw: raw [
        noteId := key.
        baseRevision := stamp.
        fields := RLabel legacy: raw.
        ^self
    ]
    key [ ^noteId ]
    base [ ^baseRevision ]
    fields [ ^fields ]
    fields: value [ fields := value ]
    trace [
        ^noteId , ':' , baseRevision printString , ':' ,
          (fields isSplit ifTrue: ['split'] ifFalse: ['legacy']) , ':' , fields wire
    ]
]

Object subclass: REditor [
    | notes pending schema |

    REditor class >> notes: initial pending: edits [
        ^self new initialize: initial pending: edits
    ]

    initialize: initial pending: edits [
        notes := Dictionary new.
        pending := OrderedCollection new.
        schema := 1.
        initial do: [:note |
            (notes includesKey: note key) ifTrue: [self error: 'duplicate note'].
            notes at: note key put: note].
        pending addAll: edits.
        ^self
    ]

    noteAt: key [ ^notes at: key ifAbsent: [nil] ]
    pending [ ^pending ]
    schema [ ^schema ]

    checkTargetsWriting: writing [
        | seen |
        seen := Set new.
        pending do: [:edit | | note |
            note := self noteAt: edit key.
            note isNil ifTrue: [^'missing-target'].
            note revision = edit base ifFalse: [^'stale-edit'].
            (seen includes: edit key) ifTrue: [^'duplicate-edit'].
            seen add: edit key.
            (writing and: [note revision = 2147483647]) ifTrue: [^'revision-limit']].
        ^nil
    ]

    reload [
        | newNotes newEdits reason |
        schema = 2 ifTrue: [^'already'].
        newNotes := OrderedCollection new.
        newEdits := OrderedCollection new.
        notes do: [:note | | value |
            value := RLabel split: note fields wire.
            value isNil ifTrue: [^'invalid-note'].
            newNotes add: (Array with: note with: value)].
        reason := self checkTargetsWriting: false.
        reason notNil ifTrue: [^reason].
        pending do: [:edit | | value |
            value := RLabel split: edit fields wire.
            value isNil ifTrue: [^'invalid-edit'].
            newEdits add: (Array with: edit with: value)].

        "Plain field changes through locally controlled objects follow validation."
        newNotes do: [:entry | entry first fields: entry second].
        newEdits do: [:entry | entry first fields: entry second].
        schema := 2.
        ^'ok'
    ]

    enqueue: edit [
        | value |
        schema = 2 ifTrue: [
            value := RLabel split: edit fields wire.
            value isNil ifTrue: [^'invalid-edit'].
            edit fields: value].
        pending add: edit.
        ^'ok'
    ]

    apply [
        | reason |
        schema = 2 ifFalse: [^'reload-first'].
        reason := self checkTargetsWriting: true.
        reason notNil ifTrue: [^reason].
        pending do: [:edit | | note |
            note := self noteAt: edit key.
            note fields: edit fields.
            note advance].
        pending := OrderedCollection new.
        ^'ok'
    ]

    dump [
        | trace |
        trace := schema printString.
        notes keys asSortedCollection do: [:key | trace := trace , ';' , (self noteAt: key) trace].
        trace := trace , ','.
        pending do: [:edit | trace := trace , ';' , edit trace].
        ^trace
    ]
]

Object subclass: ReloadExercises [
    check: condition named: label [
        condition ifFalse: [self error: label]
    ]

    oneAt: revision pending: queue [
        ^REditor notes: (Array with: (RNote key: 'n1' revision: revision raw: 'menu|blue'))
                 pending: queue
    ]

    checkFailure: editor label: label reason: expected operation: block [
        | before answer |
        before := editor dump.
        answer := block value.
        self check: answer = expected named: label.
        self check: editor dump = before named: 'mutation after rejection'.
        stdout nextPutAll: label , ',' , answer , ',unchanged'; nl
    ]

    run [
        | first second edit editor invalidNote invalidEdit stale missing duplicate limit competing replacement |
        first := RNote key: 'n1' revision: 4 raw: 'menu|blue'.
        second := RNote key: 'n2' revision: 8 raw: 'captions|open'.
        edit := REdit key: 'n1' base: 4 raw: 'menu|green'.
        editor := REditor notes: (Array with: first with: second) pending: (Array with: edit).
        self check: editor reload = 'ok' named: 'reload'.
        self check: (editor noteAt: 'n1') == first named: 'first object identity'.
        self check: (editor noteAt: 'n2') == second named: 'second object identity'.
        self check: editor pending first == edit named: 'pending edit identity'.
        self check: (first fields isSplit and: [edit fields isSplit]) named: 'upgraded payloads'.
        self check: editor reload = 'already' named: 'second reload'.
        stdout nextPutAll: 'reload,ok,' , editor schema printString , ',' ,
            first key , ',' , first revision printString , ',' , first fields wire ,
            ',' , edit fields wire; nl.
        replacement := RNote key: first key revision: first revision raw: first fields wire.
        replacement fields: first fields.
        self check: (replacement key = first key and: [(replacement == first) not]) named: 'same key does not preserve identity'.
        stdout nextPutAll: 'replacement,same-key,new-reference'; nl.
        self check: editor apply = 'ok' named: 'first apply'.
        self check: (editor noteAt: 'n1') == first named: 'first object after apply'.
        self check: editor pending isEmpty named: 'queue consumed'.
        stdout nextPutAll: 'apply,ok,' , first key , ',' , first revision printString , ',' , first fields wire; nl.
        self check: (editor enqueue: (REdit key: 'n1' base: 5 raw: 'menu|amber')) = 'ok' named: 'new edit'.
        self check: editor apply = 'ok' named: 'second apply'.
        stdout nextPutAll: 'next-edit,ok,' , first key , ',' , first revision printString , ',' , first fields wire; nl.

        invalidNote := REditor notes: (Array
            with: (RNote key: 'n1' revision: 4 raw: 'menu|blue')
            with: (RNote key: 'n2' revision: 2 raw: 'extra||delimiter')) pending: #().
        self checkFailure: invalidNote label: 'note' reason: 'invalid-note' operation: [invalidNote reload].
        invalidEdit := REditor notes: (Array
            with: (RNote key: 'n1' revision: 4 raw: 'menu|blue')
            with: (RNote key: 'n2' revision: 2 raw: 'caption|first'))
            pending: (Array with: (REdit key: 'n1' base: 4 raw: 'menu|green')
                            with: (REdit key: 'n2' base: 2 raw: '|missing')).
        self checkFailure: invalidEdit label: 'draft' reason: 'invalid-edit' operation: [invalidEdit reload].
        stale := self oneAt: 4 pending: (Array with: (REdit key: 'n1' base: 3 raw: 'menu|green')).
        self checkFailure: stale label: 'stale-before' reason: 'stale-edit' operation: [stale reload].
        missing := self oneAt: 4 pending: (Array with: (REdit key: 'n2' base: 4 raw: 'menu|green')).
        self checkFailure: missing label: 'target' reason: 'missing-target' operation: [missing reload].
        duplicate := self oneAt: 4 pending: (Array
            with: (REdit key: 'n1' base: 4 raw: 'menu|green')
            with: (REdit key: 'n1' base: 4 raw: 'menu|red')).
        self checkFailure: duplicate label: 'duplicate' reason: 'duplicate-edit' operation: [duplicate reload].
        competing := REditor notes: (Array
            with: (RNote key: 'n1' revision: 4 raw: 'menu|blue')
            with: (RNote key: 'n2' revision: 4 raw: 'caption|first'))
            pending: (Array with: (REdit key: 'n1' base: 4 raw: 'menu|green')
                            with: (REdit key: 'n2' base: 4 raw: 'caption|olive')).
        self check: competing reload = 'ok' named: 'prepare stale-after'.
        (competing noteAt: 'n2') fields: (RLabel split: 'caption|white').
        (competing noteAt: 'n2') advance.
        self checkFailure: competing label: 'stale-after' reason: 'stale-edit' operation: [competing apply].
        limit := self oneAt: 2147483647 pending: (Array with: (REdit key: 'n1' base: 2147483647 raw: 'menu|green')).
        self check: limit reload = 'ok' named: 'prepare maximum revision'.
        self checkFailure: limit label: 'limit' reason: 'revision-limit' operation: [limit apply].
        #('' 'plain' '|empty' 'empty|' 'extra|mark|text') do: [:invalid |
            self check: (RLabel split: invalid) isNil named: 'ambiguous legacy text']
    ]
]

ReloadExercises new run.
