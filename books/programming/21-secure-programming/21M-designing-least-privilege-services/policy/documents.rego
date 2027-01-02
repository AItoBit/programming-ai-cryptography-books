package documents

import rego.v1

default allow := false

known_actor if {
    is_string(input.actor.id)
    input.actor.id != ""
    input.actor.role in {"viewer", "editor", "admin"}
}

document_exists if {
    is_string(input.document.owner)
    input.document.owner != ""
    is_boolean(input.document.public)
}

allow if {
    known_actor
    document_exists
    input.document.public
    input.action == "read"
}

allow if {
    known_actor
    document_exists
    input.actor.role == "editor"
    input.actor.id == input.document.owner
    input.action in {"read", "update", "delete"}
}

allow if {
    known_actor
    document_exists
    input.actor.role == "admin"
    input.action in {"read", "update", "delete"}
}
