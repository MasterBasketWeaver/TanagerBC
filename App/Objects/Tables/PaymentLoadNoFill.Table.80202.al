table 80202 "BA Payment Load No. Fill"
{
    Caption = 'Payment Load No. Fill';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
        }
        field(2; "Dry Run"; Boolean)
        {
            Caption = 'Dry Run';
        }
        field(3; "From Entry No."; Integer)
        {
            Caption = 'From Entry No.';
            MinValue = 0;
        }
        field(4; "Batch Size"; Integer)
        {
            Caption = 'Batch Size';
        }
        field(5; "Next Entry No."; Integer)
        {
            Caption = 'Next Entry No.';
        }
        field(6; Finished; Boolean)
        {
            Caption = 'Finished';
        }
        field(7; "Payment Count"; Integer)
        {
            Caption = 'Payment Count';
        }
        field(8; "Filled Count"; Integer)
        {
            Caption = 'Filled Count';
        }
        field(9; "Vendor Ledger Entry No."; Integer)
        {
            Caption = 'Vendor Ledger Entry No.';
        }
        field(10; "Transaction No."; Integer)
        {
            Caption = 'Transaction No.';
        }
        field(11; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(12; "G/L Entry No."; Integer)
        {
            Caption = 'G/L Entry No.';
        }
        field(13; "Expected List"; Code[2048])
        {
            Caption = 'Expected List';
        }
        field(14; "Previous List"; Code[2048])
        {
            Caption = 'Previous List';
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
