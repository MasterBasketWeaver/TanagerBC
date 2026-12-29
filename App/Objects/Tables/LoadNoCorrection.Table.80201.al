table 80201 "BA Load No. Correction"
{
    Caption = 'Load No. Correction';
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer)
        {
            Caption = 'Entry No.';
        }
        field(4; "Dry Run"; Boolean)
        {
            Caption = 'Dry Run';
        }
        field(5; "Updated Count"; Integer)
        {
            Caption = 'Updated Count';
        }
        field(6; "Unchanged Count"; Integer)
        {
            Caption = 'Unchanged Count';
        }
        field(7; "Skipped Count"; Integer)
        {
            Caption = 'Skipped Count';
        }
        field(8; Result; Blob)
        {
            Caption = 'Result';
        }
        field(9; Ledger; Option)
        {
            Caption = 'Ledger';
            OptionMembers = " ",Customer,Vendor,GLEntry;
            OptionCaption = ' ,Customer,Vendor,G/L Entry';
        }
        field(10; "Ledger Entry No."; Integer)
        {
            Caption = 'Ledger Entry No.';
        }
        field(11; "Document No."; Code[20])
        {
            Caption = 'Document No.';
        }
        field(12; "Expected Load No."; Code[20])
        {
            Caption = 'Expected Load No.';
        }
        field(13; "New Load No."; Code[20])
        {
            Caption = 'New Load No.';
        }
        field(14; "Clear Load No."; Boolean)
        {
            Caption = 'Clear Load No.';
        }
        field(15; "New Reason Code"; Code[10])
        {
            Caption = 'New Reason Code';
        }
    }

    keys
    {
        key(PK; "Entry No.")
        {
            Clustered = true;
        }
    }

    procedure SetResult(ResultText: Text)
    var
        OutStream: OutStream;
    begin
        Clear(Result);
        Result.CreateOutStream(OutStream, TextEncoding::UTF8);
        OutStream.WriteText(ResultText);
    end;

    procedure GetResult(): Text
    var
        InStream: InStream;
        ResultText: Text;
    begin
        CalcFields(Result);
        if not Result.HasValue() then
            exit('');
        Result.CreateInStream(InStream, TextEncoding::UTF8);
        InStream.Read(ResultText);
        exit(ResultText);
    end;
}
