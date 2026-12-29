table 80203 "BA Load No. Fix Log"
{
    // One row per record and field that "BA Approved Load No. Fixes" looked at, kept so the values can be checked or put
    // back. A row with a New Reason Code is about the Reason Code, and its Load No. fields are blank.
    Caption = 'Load No. Fix Log';
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
            AutoIncrement = true;
        }
        field(2; "Table No."; Integer)
        {
            Caption = 'Table No.';
        }
        field(3; "Ledger Entry No."; Integer)
        {
            Caption = 'Ledger Entry No.';
        }
        field(4; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(5; "Expected Load No."; Code[20])
        {
            Caption = 'Expected Load No.';
        }
        field(6; "New Load No."; Code[20])
        {
            Caption = 'New Load No.';
        }
        field(7; "Load No. Before"; Code[20])
        {
            Caption = 'Load No. Before';
        }
        field(8; "Load No. After"; Code[20])
        {
            Caption = 'Load No. After';
        }
        field(9; Result; Option)
        {
            Caption = 'Result';
            OptionMembers = Changed,"Already Right","Skipped: Other Load No.","Skipped: Other Document","Skipped: Not Found","Skipped: Other Reason Code";
            OptionCaption = 'Changed,Already Right,Skipped: Other Load No.,Skipped: Other Document,Skipped: Not Found,Skipped: Other Reason Code';
        }
        field(10; "New Reason Code"; Code[10])
        {
            Caption = 'New Reason Code';
        }
        field(11; "Reason Code Before"; Code[10])
        {
            Caption = 'Reason Code Before';
        }
        field(12; "Reason Code After"; Code[10])
        {
            Caption = 'Reason Code After';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }
}
