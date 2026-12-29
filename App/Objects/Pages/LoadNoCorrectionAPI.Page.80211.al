page 80211 "BA Load No. Correction API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'loadNoCorrection';
    EntitySetName = 'loadNoCorrections';
    SourceTable = "BA Load No. Correction";
    ODataKeyFields = "Entry No.";
    DelayedInsert = true;
    ModifyAllowed = false;
    DeleteAllowed = false;
    Extensible = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Records)
            {
                field(entryNo; Rec."Entry No.") { }
                field(ledger; Rec.Ledger) { }
                field(ledgerEntryNo; Rec."Ledger Entry No.") { }
                field(documentNo; Rec."Document No.") { }
                field(expectedLoadNo; Rec."Expected Load No.") { }
                field(newLoadNo; Rec."New Load No.") { }
                field(clearLoadNo; Rec."Clear Load No.") { }
                field(newReasonCode; Rec."New Reason Code") { }
                field(dryRun; Rec."Dry Run") { }
                field(updatedCount; Rec."Updated Count") { Editable = false; }
                field(unchangedCount; Rec."Unchanged Count") { Editable = false; }
                field(skippedCount; Rec."Skipped Count") { Editable = false; }
                field(result; ResultText) { Editable = false; }
            }
        }
    }

    // A POST corrects one ledger entry; the response carries the counts and one result line per target.
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        LoadNoCorrections: Codeunit "BA Load No. Corrections";
    begin
        LoadNoCorrections.Run(Rec);
        Rec.Insert();
        ResultText := Rec.GetResult();
        exit(false);
    end;

    trigger OnAfterGetRecord()
    begin
        ResultText := Rec.GetResult();
    end;

    var
        ResultText: Text;
}
