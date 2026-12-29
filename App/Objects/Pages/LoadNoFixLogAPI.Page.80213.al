page 80213 "BA Load No. Fix Log API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'loadNoFixLogEntry';
    EntitySetName = 'loadNoFixLogEntries';
    SourceTable = "BA Load No. Fix Log";
    ODataKeyFields = "Entry No.";
    DelayedInsert = true;
    Editable = false;
    InsertAllowed = false;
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
                field(tableNo; Rec."Table No.") { }
                field(ledgerEntryNo; Rec."Ledger Entry No.") { }
                field(documentNo; Rec."Document No.") { }
                field(expectedLoadNo; Rec."Expected Load No.") { }
                field(newLoadNo; Rec."New Load No.") { }
                field(loadNoBefore; Rec."Load No. Before") { }
                field(loadNoAfter; Rec."Load No. After") { }
                field(newReasonCode; Rec."New Reason Code") { }
                field(reasonCodeBefore; Rec."Reason Code Before") { }
                field(reasonCodeAfter; Rec."Reason Code After") { }
                field(result; Rec.Result) { }
                field(systemCreatedAt; Rec.SystemCreatedAt) { }
            }
        }
    }
}
