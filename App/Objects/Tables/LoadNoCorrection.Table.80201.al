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
        field(2; "Include G/L Entries"; Boolean)
        {
            Caption = 'Include G/L Entries';
        }
        field(3; "Include Extra Documents"; Boolean)
        {
            Caption = 'Include Extra Documents';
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
