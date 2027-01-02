package documents_test

import rego.v1
import data.documents.allow

test_missing_is_denied if {
    not allow with input as {}
}

test_private_editor_owner if {
    allow with input as {"actor": {"id":"alice","role":"editor"},
        "document": {"owner":"alice","public":false}, "action":"update"}
}

test_public_is_not_editable_by_viewer if {
    not allow with input as {"actor": {"id":"alice","role":"viewer"},
        "document": {"owner":"alice","public":true}, "action":"update"}
}

test_unknown_role_cannot_read_public if {
    not allow with input as {"actor": {"id":"alice","role":"unknown"},
        "document": {"owner":"alice","public":true}, "action":"read"}
}

test_admin_cannot_invoke_unknown_action if {
    not allow with input as {"actor": {"id":"admin-id","role":"admin"},
        "document": {"owner":"alice","public":false}, "action":"copy"}
}
